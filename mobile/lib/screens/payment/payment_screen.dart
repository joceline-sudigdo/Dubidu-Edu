import 'dart:async';

import 'package:clock/clock.dart';
import 'package:cross_file/cross_file.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/payment.dart';
import '../../router/role_tabs.dart';
import '../../services/api_errors.dart';
import '../../services/parent_home.dart';
import '../../services/payments.dart';
import '../../services/session.dart';
import '../../services/teacher_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/form_screen.dart' show SecureNote;
import '../../widgets/image_viewer.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/qr_code.dart';
import '../../widgets/tappable.dart';
import '../../widgets/upload_box.dart';

/// Pembayaran satu tagihan: transfer tepat nominalnya, unggah bukti, lalu tunggu konfirmasi admin.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  static const _checkEvery = Duration(seconds: 15);
  static const _minSenderLength = 2;

  late final TextEditingController _sender;
  late final Timer _timer;
  String? _methodId;
  XFile? _proof;
  bool _busy = false;

  AsyncNotifierProvider<BillNotifier, Bill> get _bill => billProvider(widget.id);

  @override
  void initState() {
    super.initState();
    _sender = TextEditingController(text: ref.read(sessionProvider)?.name);
    _timer = Timer.periodic(_checkEvery, (_) {
      if (ref.read(_bill).value?.payment.status == PaymentStatus.verifying) _refresh();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    _sender.dispose();
    super.dispose();
  }

  void _refresh() => ref.invalidate(_bill);

  Future<void> _checkStatus() async {
    setState(() => _busy = true);
    try {
      final bill = await ref.refresh(_bill.future);
      if (mounted && bill.payment.status == PaymentStatus.verifying) {
        await showAlert(
          context,
          'Masih dicek admin',
          'Kamu akan mendapat notifikasi setelah pembayaranmu dikonfirmasi.',
        );
      }
    } catch (error) {
      if (mounted) await showAlert(context, 'Gagal memuat', errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit(TransferMethod method) async {
    setState(() => _busy = true);
    try {
      await ref
          .read(_bill.notifier)
          .submitProof(_proof!, methodId: method.id, sender: _sender.text.trim());
      _proof = null; // kalau ditolak, bukti barunya dipilih lagi
    } catch (error) {
      if (mounted) await showAlert(context, 'Bukti belum terkirim', errorMessage(error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _goHome() => context.go(ref.read(sessionProvider)!.role.tabs.home);

  @override
  Widget build(BuildContext context) {
    ref.listen(_bill, (previous, next) {
      final paid = next.value?.payment.status == PaymentStatus.paid;
      if (paid && previous?.value?.payment.status != PaymentStatus.paid) {
        ref
          ..invalidate(parentHomeProvider)
          ..invalidate(teacherHomeProvider); // status Plus di beranda
      }
    });
    final async = ref.watch(_bill);
    final bill = async.value;
    if (bill == null) {
      return _screen([
        switch (async.error) {
          ApiException(status: 403 || 404) when !async.isLoading => const EmptyState(
            title: 'Tagihan tidak ditemukan',
          ),
          final error => LoadState(error: async.isLoading ? null : error, onRetry: _refresh),
        },
      ]);
    }
    final (:payment, :guide) = bill;
    return switch (payment.status) {
      PaymentStatus.paid => _screen(_paid(payment)),
      PaymentStatus.verifying => _screen(_verifying(payment)),
      PaymentStatus.pending when guide != null => _screen(
        _transfer(payment, guide),
        title: 'Selesaikan Pembayaran',
      ),
      final status => _screen([
        ClayCard(
          child: Column(
            spacing: 10,
            children: [
              const Icon(Feather.xCircle, size: 32, color: AppColors.red),
              AppText(
                status == PaymentStatus.expired
                    ? 'Batas waktu pembayaran sudah lewat. Silakan pesan ulang.'
                    : 'Pembayaran dibatalkan.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        PrimaryButton(
          title: 'Kembali',
          onPressed: () => context.canPop() ? context.pop() : _goHome(),
        ),
      ]),
    };
  }

  Widget _screen(List<Widget> children, {String title = 'Pembayaran'}) => AppScreen(
    header: ScreenHeader(title: title),
    children: children,
  );

  List<Widget> _paid(Payment payment) => [
    const _StatusHero(
      icon: Feather.check,
      color: Colors.white,
      background: AppColors.green,
      title: 'Pembayaran Berhasil!',
      message:
          'Terima kasih, pembayaran kamu sudah dikonfirmasi dan tersimpan di riwayat transaksi.',
    ),
    _Summary(payment, totalLabel: 'Total Dibayar'),
    PrimaryButton(title: 'Selesai', onPressed: _goHome),
  ];

  List<Widget> _verifying(Payment payment) => [
    const _StatusHero(
      icon: Mci.timerSand,
      color: AppColors.yellowDark,
      background: AppColors.yellowSoft,
      title: 'Menunggu Konfirmasi',
      message:
          'Bukti transfer sudah kami terima. Admin akan mengecek dan mengonfirmasi, biasanya '
          'kurang dari 1 jam pada jam kerja. Kamu akan mendapat notifikasi setelah lunas.',
    ),
    _Summary(payment, totalLabel: 'Nominal Transfer'),
    PrimaryButton(
      title: _busy ? 'Mengecek…' : 'Cek Status',
      icon: Feather.refreshCw,
      onPressed: _busy ? null : _checkStatus,
    ),
    SoftButton(title: 'Kembali ke beranda', onTap: _goHome),
  ];

  List<Widget> _transfer(Payment payment, TransferGuide guide) {
    final methods = guide.methods;
    final method =
        methods.where((method) => method.id == _methodId).firstOrNull ?? methods.firstOrNull;
    return [
      if (payment.rejectReason case final reason?)
        ClayCard(
          edge: AppColors.red,
          edgeWidth: const EdgeInsets.all(1),
          child: Row(
            spacing: 10,
            children: [
              const Icon(Feather.alertTriangle, size: 18, color: AppColors.red),
              Expanded(
                child: AppText(
                  'Bukti sebelumnya ditolak: ${reason.replaceFirst(RegExp(r'\.$'), '')}. '
                  'Silakan unggah ulang bukti yang benar.',
                  variant: AppTextVariant.caption,
                ),
              ),
            ],
          ),
        ),
      ClayCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            const AppText('Transfer tepat sebesar', variant: AppTextVariant.caption),
            _CopyRow(
              label: 'Salin nominal',
              text: formatRupiah(guide.amount),
              value: '${guide.amount}',
              style: AppFonts.heading(26, height: 34, color: AppColors.primaryDark),
            ),
            Text.rich(
              TextSpan(
                text: 'Termasuk kode unik ',
                children: [
                  TextSpan(text: '${guide.uniqueCode}', style: AppFonts.bodyBold(13)),
                  const TextSpan(text: ' agar pembayaranmu cepat dikenali.'),
                ],
              ),
              style: AppFonts.body(13, height: 18, color: AppColors.textSecondary),
            ),
            _Countdown(until: guide.expiresAt, onExpire: _refresh),
          ],
        ),
      ),
      const SectionHeader('Pilih Tujuan Transfer'),
      if (methods.isEmpty)
        const ClayCard(
          child: AppText(
            'Tujuan transfer belum tersedia. Hubungi tim Dubidu lewat menu Bantuan.',
            variant: AppTextVariant.caption,
          ),
        ),
      for (final option in methods)
        _MethodOption(
          option,
          selected: option == method,
          onTap: () => setState(() => _methodId = option.id),
        ),
      if (method != null) _Destination(method, amount: guide.amount),
      const SectionHeader('Unggah Bukti Transfer'),
      UploadBox(
        title: 'Ketuk untuk memilih screenshot / foto bukti transfer',
        icon: Feather.uploadCloud,
        file: _proof,
        onChanged: (file) => setState(() => _proof = file),
      ),
      AppTextField(
        label: 'Nama pemilik akun pengirim',
        icon: Feather.user,
        controller: _sender,
        placeholder: 'Sesuai nama di rekening / GoPay',
        textCapitalization: TextCapitalization.words,
        onChanged: (_) => setState(() {}),
      ),
      PrimaryButton(
        title: _busy ? 'Mengirim bukti…' : 'Kirim Bukti Transfer',
        icon: Feather.send,
        onPressed:
            _busy ||
                method == null ||
                _proof == null ||
                _sender.text.trim().length < _minSenderLength
            ? null
            : () => _submit(method),
      ),
      const SecureNote(
        text: 'Pastikan nominal sama persis. Dana tersimpan aman sampai layanan selesai.',
      ),
    ];
  }
}

class _StatusHero extends StatelessWidget {
  const _StatusHero({
    required this.icon,
    required this.color,
    required this.background,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final Color background;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Column(
      spacing: 12,
      children: [
        CircleAvatar(
          radius: 44,
          backgroundColor: background,
          child: Icon(icon, size: 42, color: color),
        ),
        AppText(title, textAlign: TextAlign.center, style: AppFonts.heading(22, height: 30)),
        AppText(message, textAlign: TextAlign.center, color: AppColors.textSecondary),
      ],
    ),
  );
}

class _Summary extends StatelessWidget {
  const _Summary(this.payment, {required this.totalLabel});

  final Payment payment;
  final String totalLabel;

  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value, TextStyle style) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        spacing: 12,
        children: [
          AppText(label, variant: AppTextVariant.caption),
          Expanded(
            child: AppText(value, textAlign: TextAlign.right, style: style),
          ),
        ],
      ),
    );
    return ClayCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
      child: Column(
        children: [
          row('No. Invoice', payment.invoiceNo, AppFonts.bodyBold(15)),
          const Divider(height: 1, color: AppColors.border),
          row(
            totalLabel,
            formatRupiah(payment.total),
            AppFonts.bodyBold(17, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _MethodOption extends StatelessWidget {
  const _MethodOption(this.method, {required this.selected, required this.onTap});

  final TransferMethod method;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    selected: selected,
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppRadius.lg),
    child: Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: selected ? AppColors.primarySoft : Colors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: selected ? AppColors.primary : Colors.transparent, width: 1.5),
        boxShadow: AppShadow.soft,
      ),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: selected ? Colors.white : AppColors.primarySoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              method.isQris ? Mci.qrcodeScan : Mci.bank,
              size: 22,
              color: AppColors.primary,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(method.label, style: AppFonts.bodyBold(15)),
                AppText('a.n. ${method.accountName}', variant: AppTextVariant.caption),
              ],
            ),
          ),
          Container(
            width: 22,
            height: 22,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.textMuted,
                width: 2,
              ),
            ),
            child: selected ? const CircleAvatar(backgroundColor: AppColors.primary) : null,
          ),
        ],
      ),
    ),
  );
}

/// Kode QRIS atau nomor rekening tujuan.
class _Destination extends StatelessWidget {
  const _Destination(this.method, {required this.amount});

  final TransferMethod method;
  final int amount;

  @override
  Widget build(BuildContext context) => ClayCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        ...switch (method) {
          TransferMethod(isQris: true, :final qrText?) => _dynamicQr(qrText),
          TransferMethod(isQris: true, :final qrImageUrl?) => _staticQr(context, qrImageUrl),
          _ => _account(),
        },
        if (method.instructions case final instructions?)
          AppText(instructions, variant: AppTextVariant.caption),
      ],
    ),
  );

  List<Widget> _dynamicQr(String text) => [
    Center(
      child: FittedBox(child: QrCode(text, label: 'Kode QRIS ${formatRupiah(amount)}')),
    ),
    Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.greenSoft,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            const Icon(Feather.zap, size: 13, color: AppColors.green),
            Flexible(
              child: AppText(
                'Nominal ${formatRupiah(amount)} terisi otomatis',
                style: AppFonts.bodyBold(12, color: AppColors.green),
              ),
            ),
          ],
        ),
      ),
    ),
    const AppText(
      'Scan dengan GoPay, m-banking, atau e-wallet apa pun. Bayar dari HP ini? Tangkap layar QR '
      'ini, lalu pilih "unggah dari galeri" di aplikasi pembayaranmu.',
      variant: AppTextVariant.caption,
      textAlign: TextAlign.center,
    ),
  ];

  List<Widget> _staticQr(BuildContext context, String url) => [
    Center(
      child: Tappable(
        label: 'Perbesar kode QRIS',
        onTap: () => showImages(context, [NetworkImage(url)]),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Image.network(
            url,
            width: 230,
            height: 230,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const SizedBox.square(
              dimension: 230,
              child: ColoredBox(
                color: AppColors.surface,
                child: Icon(Feather.image, size: 40, color: AppColors.textMuted),
              ),
            ),
          ),
        ),
      ),
    ),
    const AppText(
      'Scan dengan GoPay, m-banking, atau e-wallet apa pun. Ketuk untuk memperbesar.',
      variant: AppTextVariant.caption,
      textAlign: TextAlign.center,
    ),
  ];

  List<Widget> _account() => [
    AppText([?method.bankName, 'Nomor rekening'].join(' · '), variant: AppTextVariant.caption),
    _CopyRow(
      label: 'Salin nomor rekening',
      text: method.accountNumber ?? '-',
      value: method.accountNumber ?? '',
      style: AppFonts.heading(18, height: 26),
    ),
    AppText('a.n. ${method.accountName}', variant: AppTextVariant.caption),
  ];
}

class _CopyRow extends StatefulWidget {
  const _CopyRow({
    required this.label,
    required this.text,
    required this.value,
    required this.style,
  });

  /// Nama tombol untuk pembaca layar.
  final String label;
  final String text;

  /// Yang disalin, tanpa titik atau "Rp".
  final String value;
  final TextStyle style;

  @override
  State<_CopyRow> createState() => _CopyRowState();
}

class _CopyRowState extends State<_CopyRow> {
  Timer? _reset;

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.value));
    if (!mounted) return;
    _reset?.cancel();
    setState(() {
      _reset = Timer(const Duration(milliseconds: 1500), () => setState(() => _reset = null));
    });
  }

  @override
  Widget build(BuildContext context) {
    final copied = _reset != null;
    final color = copied ? Colors.white : AppColors.primary;
    return Row(
      spacing: 10,
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AppText(widget.text, style: widget.style),
          ),
        ),
        Tappable(
          label: copied ? 'Disalin' : widget.label,
          onTap: _copy,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: copied ? AppColors.primary : AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Row(
              spacing: 4,
              children: [
                Icon(copied ? Feather.check : Feather.copy, size: 14, color: color),
                AppText(copied ? 'Disalin' : 'Salin', style: AppFonts.bodyBold(13, color: color)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Sisa waktu membayar.
class _Countdown extends StatefulWidget {
  const _Countdown({required this.until, required this.onExpire});

  final DateTime until;
  final VoidCallback onExpire;

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  late final Timer _timer;
  bool _expired = false;

  Duration get _left {
    final left = widget.until.difference(clock.now());
    return left.isNegative ? Duration.zero : left;
  }

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() {});
      final expired = _left == Duration.zero;
      if (expired && !_expired) widget.onExpire();
      _expired = expired;
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String pad(int value) => '$value'.padLeft(2, '0');
    final left = _left;
    final time = [
      if (left.inHours > 0) pad(left.inHours),
      pad(left.inMinutes % 60),
      pad(left.inSeconds % 60),
    ].join(':');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.yellowSoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          const Icon(Feather.clock, size: 14, color: AppColors.yellowDark),
          Text.rich(
            TextSpan(
              text: 'Bayar dalam ',
              children: [
                TextSpan(
                  text: time,
                  style: AppFonts.bodyBold(13, color: AppColors.yellowDark).copyWith(
                    // angka tidak bergeser tiap detik
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            style: AppFonts.body(13, color: AppColors.yellowDark),
          ),
        ],
      ),
    );
  }
}
