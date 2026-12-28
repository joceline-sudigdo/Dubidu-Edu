import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/tone.dart';
import '../../services/payment_methods.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/menu_card.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';

enum _Action { makeMain, remove }

const _minDigits = 6;

extension on PaymentMethodType {
  Color get color => switch (this) {
    PaymentMethodType.gopay => const Color(0xFF00AED6),
    PaymentMethodType.ovo => const Color(0xFF4C2A86),
    PaymentMethodType.card => AppColors.primaryDark,
  };

  IconData get icon => this == PaymentMethodType.card ? Mci.creditCard : Mci.wallet;
}

/// Metode pembayaran orang tua.
class PaymentMethodsScreen extends ConsumerWidget {
  const PaymentMethodsScreen({super.key});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final type = await showOptions(
      context,
      title: 'Tambah metode pembayaran',
      options: [
        for (final type in PaymentMethodType.values)
          SheetOption(
            value: type,
            label: type.label,
            icon: type == PaymentMethodType.card ? Feather.creditCard : Feather.smartphone,
          ),
      ],
    );
    if (type == null || !context.mounted) return;
    final number = await showPrompt(
      context,
      title: 'Tambah ${type.label}',
      label: type.question,
      keyboardType: TextInputType.number,
      validate: (value) => value.replaceAll(RegExp(r'\D'), '').length < _minDigits
          ? 'Nomor belum valid. Periksa kembali nomornya ya.'
          : null,
    );
    if (number == null || !context.mounted) return;
    ref.read(paymentMethodsProvider.notifier).add(type, number);
    await showAlert(
      context,
      'Berhasil disimpan',
      '${type.label} sudah ditambahkan.',
      kind: AlertKind.success,
    );
  }

  Future<void> _manage(
    BuildContext context,
    WidgetRef ref,
    PaymentMethod method, {
    required bool main,
  }) async {
    final label = method.type.label;
    final action = await showOptions(
      context,
      title: label,
      options: [
        if (!main)
          const SheetOption(
            value: _Action.makeMain,
            label: 'Jadikan utama',
            icon: Feather.checkCircle,
          ),
        const SheetOption(
          value: _Action.remove,
          label: 'Hapus',
          icon: Feather.trash2,
          destructive: true,
        ),
      ],
    );
    if (!context.mounted) return;
    final methods = ref.read(paymentMethodsProvider.notifier);
    switch (action) {
      case _Action.makeMain:
        methods.makeMain(method);
      case _Action.remove:
        final remove = await showConfirm(
          context,
          'Hapus $label?',
          'Metode ini tidak akan muncul lagi di daftarmu.',
          confirm: 'Hapus',
          destructive: true,
        );
        if (remove) methods.remove(method);
      case null:
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final methods = ref.watch(paymentMethodsProvider).value;
    return AppScreen(
      header: const ScreenHeader(title: 'Metode Pembayaran'),
      children: [
        const AppText(
          'Catat metode yang biasa kamu pakai. Pembayaran di Dubidu saat ini lewat QRIS atau '
          'transfer bank, jadi keduanya selalu tersedia tanpa perlu disimpan.',
          variant: AppTextVariant.caption,
        ),
        const SectionHeader('Tersimpan'),
        MenuCard(
          children: [
            if (methods == null || methods.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: AppText('Belum ada yang tersimpan.', variant: AppTextVariant.caption),
              )
            else
              for (final (index, method) in methods.indexed)
                _MethodRow(
                  method,
                  main: index == 0,
                  onTap: () => _manage(context, ref, method, main: index == 0),
                ),
          ],
        ),
        PrimaryButton(
          title: 'Tambah Metode',
          leading: const Icon(Feather.plus, size: 20, color: Colors.white),
          onPressed: methods == null ? null : () => _add(context, ref),
        ),
        const SecureNote(text: 'Hanya 4 angka terakhir yang disimpan, dan hanya di perangkat ini.'),
      ],
    );
  }
}

class _MethodRow extends StatelessWidget {
  const _MethodRow(this.method, {required this.main, required this.onTap});

  final PaymentMethod method;
  final bool main;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        spacing: 12,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: method.type.color,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(method.type.icon, size: 20, color: Colors.white),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Flexible(child: AppText(method.type.label, style: AppFonts.bodyBold(15))),
                    if (main) const Pill('Utama', tone: Tone.green, solid: true),
                  ],
                ),
                AppText('•••• ${method.lastDigits}', variant: AppTextVariant.caption),
              ],
            ),
          ),
          const Icon(Feather.moreVertical, size: 18, color: AppColors.textSecondary),
        ],
      ),
    ),
  );
}
