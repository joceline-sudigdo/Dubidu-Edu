import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/payout.dart';
import '../../services/api_errors.dart';
import '../../services/payouts.dart';
import '../../services/session.dart';
import '../../services/validation.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/form_screen.dart';
import '../../widgets/primary_button.dart';

const _banks = ['BCA', 'Mandiri', 'BNI', 'BRI', 'BSI'];

const _minDigits = 6;

/// Isi atau ganti rekening tujuan: bank, nomor, lalu nama pemiliknya.
Future<void> editPayoutAccount(BuildContext context, WidgetRef ref) async {
  final bank = await showOptions(
    context,
    title: 'Pilih bank',
    options: [for (final bank in _banks) SheetOption(value: bank, label: bank, icon: Mci.bank)],
  );
  if (bank == null || !context.mounted) return;
  final number = await showPrompt(
    context,
    title: 'Rekening $bank',
    label: 'Nomor rekening',
    keyboardType: TextInputType.number,
    submit: 'Lanjut',
    maxLength: 30,
    validate: (value) =>
        !RegExp(r'^[\d -]+$').hasMatch(value) ||
            value.replaceAll(RegExp(r'\D'), '').length < _minDigits
        ? 'Nomor rekening belum valid. Periksa kembali nomornya ya.'
        : null,
  );
  if (number == null || !context.mounted) return;
  final owner = await showPrompt(
    context,
    title: 'Nama pemilik rekening',
    message: 'Tulis sesuai buku tabungan.',
    label: 'Nama pemilik',
    initial: withoutTitle(ref.read(sessionProvider)?.name ?? ''),
    maxLength: 80,
    validate: (value) => requiredError(value, 'Nama pemilik', min: 3),
  );
  if (owner == null || !context.mounted) return;
  try {
    await ref.read(payoutActionsProvider).saveAccount(bank: bank, number: number, owner: owner);
    if (context.mounted) {
      await showAlert(
        context,
        'Rekening disimpan',
        'Pencairan berikutnya akan ditransfer ke rekening ini.',
        kind: AlertKind.success,
      );
    }
  } on Exception catch (error) {
    if (context.mounted) await showAlert(context, 'Rekening belum tersimpan', errorMessage(error));
  }
}

/// Rekening pencairan shadow teacher dan psikolog.
class PayoutAccountScreen extends ConsumerWidget {
  const PayoutAccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(payoutBalanceProvider);
    final balance = async.value;
    final account = balance?.account;
    return AppScreen(
      header: const ScreenHeader(title: 'Rekening Pencairan'),
      children: [
        const AppText(
          'Pendapatanmu ditransfer ke rekening ini setiap kali kamu mengajukan pencairan.',
          variant: AppTextVariant.caption,
        ),
        if (balance == null)
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(payoutBalanceProvider),
          )
        else ...[
          if (account == null)
            const ClayCard(
              child: EmptyState(
                title: 'Belum ada rekening',
                subtitle: 'Tambahkan rekening supaya pendapatanmu bisa dicairkan.',
              ),
            )
          else
            ClayCard(child: AccountRow(account)),
          PrimaryButton(
            title: account == null ? 'Tambah Rekening' : 'Ganti Rekening',
            leading: Icon(
              account == null ? Feather.plus : Feather.edit2,
              size: 20,
              color: Colors.white,
            ),
            onPressed: () => editPayoutAccount(context, ref),
          ),
          const SecureNote(
            text: 'Nomor lengkapnya hanya dipakai tim Dubidu untuk mentransfer pendapatanmu.',
          ),
        ],
      ],
    );
  }
}

class AccountRow extends StatelessWidget {
  const AccountRow(this.account, {super.key, this.right});

  final PayoutAccount account;
  final Widget? right;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: AppColors.primaryDark,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: const Icon(Mci.bank, size: 20, color: Colors.white),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppText(account.label, style: AppFonts.bodyBold(15)),
            AppText('a.n. ${account.owner}', variant: AppTextVariant.caption),
          ],
        ),
      ),
      ?right,
    ],
  );
}
