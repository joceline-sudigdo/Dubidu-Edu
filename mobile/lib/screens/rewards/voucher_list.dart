import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/rewards.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_text.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/edge_scroll.dart';
import '../../widgets/tappable.dart';
import 'reward_style.dart';

/// Voucher yang masih berlaku, digeser ke samping.
class VoucherList extends StatelessWidget {
  const VoucherList({super.key, required this.vouchers, required this.rewards});

  final List<Voucher> vouchers;

  /// Untuk ikon dan keterangan voucher.
  final List<Reward> rewards;

  @override
  Widget build(BuildContext context) {
    if (vouchers.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          spacing: 10,
          children: [
            Icon(Feather.tag, size: 18, color: AppColors.textMuted),
            Expanded(
              child: AppText(
                'Belum ada voucher. Tukar ikanmu dengan hadiah di bawah, nanti vouchernya muncul '
                'di sini.',
                variant: AppTextVariant.caption,
              ),
            ),
          ],
        ),
      );
    }
    return EdgeScroll(
      spacing: 12,
      children: [
        for (final voucher in vouchers)
          _VoucherCard(
            voucher,
            reward: rewards.where((reward) => reward.id == voucher.rewardId).firstOrNull,
          ),
      ],
    );
  }
}

class _VoucherCard extends StatelessWidget {
  const _VoucherCard(this.voucher, {required this.reward});

  final Voucher voucher;

  /// `null` = hadiahnya sudah tidak ditawarkan.
  final Reward? reward;

  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: voucher.code));
    if (context.mounted) {
      await showAlert(
        context,
        'Kode tersalin',
        '${voucher.code} siap ditempel.',
        kind: AlertKind.success,
      );
    }
  }

  Future<void> _open(BuildContext context) async {
    final copy = await showConfirm(
      context,
      voucher.title,
      [
        'Kode voucher: ${voucher.code}',
        ?reward?.subtitle,
        'Berlaku sampai ${voucher.expiresOn}.',
      ].join('\n'),
      confirm: 'Salin kode',
      cancel: 'Tutup',
      kind: AlertKind.info,
    );
    if (copy && context.mounted) await _copy(context);
  }

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = rewardStyle(reward?.icon);
    return Stack(
      children: [
        Tappable(
          onTap: () => _open(context),
          child: Container(
            width: 260,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadow.soft,
            ),
            child: Row(
              spacing: 10,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: tone.background,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(icon, size: 22, color: tone.foreground),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppText(voucher.title, maxLines: 1, style: AppFonts.bodyBold(14, height: 20)),
                      AppText(
                        'Sampai ${voucher.expiresOn}',
                        maxLines: 1,
                        variant: AppTextVariant.caption,
                      ),
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.fromLTRB(8, 5, 34, 5),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(color: AppColors.primary),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: AppText(
                            voucher.code,
                            style: AppFonts.bodyBold(
                              12,
                              color: AppColors.primaryDark,
                            ).copyWith(letterSpacing: 0.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        // di atas kartunya supaya punya ketukan sendiri
        Positioned(
          right: 6,
          bottom: 5,
          child: Tappable(
            label: 'Salin kode ${voucher.code}',
            onTap: () => _copy(context),
            child: const Padding(
              padding: EdgeInsets.all(12),
              child: Icon(Feather.copy, size: 15, color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }
}
