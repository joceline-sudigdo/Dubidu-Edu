import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/payout.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/payouts.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../account/profile_parts.dart';
import 'payout_account_screen.dart';

/// Pencairan pendapatan shadow teacher dan psikolog ke rekening bank.
class PayoutScreen extends ConsumerStatefulWidget {
  const PayoutScreen({super.key});

  @override
  ConsumerState<PayoutScreen> createState() => _PayoutScreenState();
}

class _PayoutScreenState extends ConsumerState<PayoutScreen> {
  static const _shortcuts = [('25%', 0.25), ('50%', 0.5), ('Semua', 1.0)];
  static const _maxHistory = 3;

  final _amount = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  int get _value => int.tryParse(_amount.text.replaceAll('.', '')) ?? 0;

  void _fill(PayoutBalance balance, double part) {
    // dibulatkan ke bawah ke kelipatan seribu
    final value = (balance.available * part / 1000).floor() * 1000;
    setState(() => _amount.text = value == 0 ? '' : formatNumber(value));
  }

  String? _error(PayoutBalance balance) {
    if (_value == 0) return null;
    if (_value < balance.minimum) return 'Minimal pencairan ${formatRupiah(balance.minimum)}';
    if (_value > balance.available) return 'Melebihi saldo yang bisa dicairkan';
    return null;
  }

  Future<void> _submit(PayoutBalance balance) async {
    final amount = _value;
    final account = balance.account;
    if (account == null) {
      final add = await showConfirm(
        context,
        'Belum ada rekening',
        'Tambahkan rekening tujuan dulu sebelum mencairkan pendapatan.',
        confirm: 'Tambah rekening',
      );
      if (add && mounted) await editPayoutAccount(context, ref);
      return;
    }
    final received = formatRupiah(amount - balance.fee);
    final yes = await showConfirm(
      context,
      'Cairkan pendapatan?',
      '${formatRupiah(amount)} dicairkan ke ${account.label} a.n. ${account.owner}. Setelah biaya '
          'transfer ${formatRupiah(balance.fee)}, kamu menerima $received.',
      confirm: 'Cairkan',
    );
    if (!yes || !mounted) return;
    setState(() => _sending = true);
    try {
      await ref.read(payoutActionsProvider).withdraw(amount);
    } on Exception catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      await showAlert(context, 'Pencairan belum diajukan', errorMessage(error));
      return;
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _amount.clear();
    });
    await showAlert(
      context,
      'Pencairan berhasil diajukan',
      '$received akan masuk ke ${account.label} maksimal 1x24 jam kerja.',
      kind: AlertKind.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Pencairan');
    final async = ref.watch(payoutBalanceProvider);
    final balance = async.value;
    if (balance == null) {
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(payoutBalanceProvider),
          ),
        ],
      );
    }

    final error = _error(balance);
    final valid = _value > 0 && error == null;
    final account = balance.account;
    final history = ref.watch(payoutsProvider).value ?? const [];
    return AppScreen(
      header: header,
      footer: PrimaryButton(
        title: _sending ? 'Mengirim...' : 'Ajukan Pencairan',
        onPressed: !valid || _sending ? null : () => _submit(balance),
      ),
      children: [
        _BalanceCard(balance),
        AppTextField(
          label: 'Jumlah pencairan (Rp)',
          controller: _amount,
          placeholder: 'Minimal ${formatRupiah(balance.minimum)}',
          keyboardType: TextInputType.number,
          inputFormatters: const [ThousandsFormatter()],
          error: error,
          onChanged: (_) => setState(() {}),
        ),
        Row(
          spacing: 8,
          children: [
            for (final (label, part) in _shortcuts)
              Expanded(
                child: Pill(
                  label,
                  tone: Tone.blue,
                  large: true,
                  expand: true,
                  onTap: balance.available < 1000 ? null : () => _fill(balance, part),
                ),
              ),
          ],
        ),
        if (valid)
          ClayCard(
            child: Column(
              spacing: 12,
              children: [
                _SumRow('Jumlah dicairkan', formatRupiah(_value)),
                _SumRow('Biaya transfer', '-${formatRupiah(balance.fee)}'),
                const Divider(height: 1, color: AppColors.border),
                _SumRow(
                  'Diterima di rekening',
                  formatRupiah(math.max(0, _value - balance.fee)),
                  bold: true,
                ),
              ],
            ),
          ),
        SectionHeader(
          'Rekening tujuan',
          right: HeaderLink(
            account == null ? 'Tambah' : 'Ubah',
            onTap: () => editPayoutAccount(context, ref),
          ),
        ),
        ClayCard(
          child: account == null
              ? const AppText('Belum ada rekening tujuan.', variant: AppTextVariant.caption)
              : AccountRow(account),
        ),
        if (history.isNotEmpty) ...[
          SectionHeader(
            'Pencairan terakhir',
            right: HeaderLink('Semua', onTap: () => context.push('/riwayat-transaksi')),
          ),
          ClayCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: Column(
              children: [
                for (final (i, payout) in history.take(_maxHistory).indexed) ...[
                  if (i > 0) const Divider(height: 1, color: AppColors.border),
                  _PayoutRow(payout),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard(this.balance);

  final PayoutBalance balance;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [AppColors.primary, AppColors.primaryDark],
      ),
      borderRadius: BorderRadius.circular(AppRadius.lg),
      boxShadow: AppShadow.button,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 4,
      children: [
        AppText('Saldo bisa dicairkan', style: AppFonts.body(14, color: const Color(0xE6FFFFFF))),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: AppText(
            formatRupiah(balance.available),
            style: AppFonts.heading(30, height: 40, color: Colors.white),
          ),
        ),
        if (balance.held > 0)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Feather.clock, size: 14, color: Colors.white),
              ),
              Expanded(
                child: AppText(
                  '${formatRupiah(balance.held)} masih ditahan. ${balance.heldNote}',
                  style: AppFonts.body(13, height: 18, color: Colors.white),
                ),
              ),
            ],
          ),
      ],
    ),
  );
}

class _SumRow extends StatelessWidget {
  const _SumRow(this.label, this.value, {this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Row(
      spacing: 8,
      children: [
        Expanded(child: AppText(label, style: bold ? AppFonts.bodyBold(15) : null)),
        AppText(
          value,
          style: bold ? AppFonts.bodyBold(16, color: AppColors.primaryDark) : AppFonts.body(15),
        ),
      ],
    ),
  );
}

class _PayoutRow extends StatelessWidget {
  const _PayoutRow(this.payout);

  final Payout payout;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      spacing: 10,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(formatRupiah(payout.amount), style: AppFonts.bodyBold(15)),
              AppText('${payout.date} · ${payout.destination}', variant: AppTextVariant.caption),
              if (payout.rejectReason case final reason?)
                AppText(reason, variant: AppTextVariant.caption, color: AppColors.red),
            ],
          ),
        ),
        Pill(payout.status.label, tone: payout.status.tone),
      ],
    ),
  );
}

/// Hanya angka, dengan titik ribuan: 1250000 → 1.250.000.
class ThousandsFormatter extends TextInputFormatter {
  const ThousandsFormatter();

  static const _maxDigits = 12;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > _maxDigits) return oldValue;
    final value = int.tryParse(digits);
    final text = value == null || value == 0 ? '' : formatNumber(value);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
