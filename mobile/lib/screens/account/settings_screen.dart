import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../services/account.dart';
import '../../services/api_errors.dart';
import '../../services/auth_service.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/menu_card.dart';

const _notifications = [
  (NotificationSetting.notifPush, 'Notifikasi push', 'Kabar penting langsung ke HP'),
  (NotificationSetting.notifChat, 'Pesan chat', 'Saat ada pesan baru'),
  (NotificationSetting.notifReport, 'Laporan & jadwal', 'Laporan sesi dan pengingat jadwal'),
  (NotificationSetting.notifPromo, 'Promo & info', 'Diskon Dubidu Plus dan event komunitas'),
];

const _version = '1.0.0';
const _deleteWord = 'HAPUS';

/// Pengaturan akun untuk semua peran.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final leave = await showConfirm(
      context,
      'Keluar dari akun?',
      'Kamu perlu login lagi untuk masuk.',
      confirm: 'Keluar',
      destructive: true,
    );
    if (leave && context.mounted) await ref.read(authProvider).signOut();
  }

  Future<void> _deleteAccount(BuildContext context, WidgetRef ref) async {
    final proceed = await showConfirm(
      context,
      'Hapus akun?',
      'Semua data kamu akan dihapus permanen dan tidak bisa dikembalikan.',
      confirm: 'Lanjutkan',
      destructive: true,
    );
    if (!proceed || !context.mounted) return;
    // konfirmasi kedua supaya tidak terpencet
    final typed = await showPrompt(
      context,
      title: 'Ketik $_deleteWord untuk konfirmasi',
      message: 'Kontrak aktif, ikan, dan voucher kamu juga akan hilang.',
      label: 'Konfirmasi',
      placeholder: _deleteWord,
      submit: 'Hapus akun',
      destructive: true,
      validate: (value) =>
          value.toUpperCase() == _deleteWord ? null : 'Ketik $_deleteWord untuk melanjutkan.',
    );
    if (typed == null || !context.mounted) return;
    try {
      await ref.read(accountActionsProvider).delete();
      if (!context.mounted) return;
      await showAlert(
        context,
        'Akun berhasil dihapus',
        'Terima kasih sudah menjadi bagian dari Dubidu.',
        kind: AlertKind.success,
      );
      if (context.mounted) await ref.read(authProvider).signOut();
    } on Exception catch (error) {
      if (context.mounted) await showAlert(context, 'Akun belum terhapus', errorMessage(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final role = ref.watch(sessionProvider)?.role;
    void open(String path) => context.push(path);
    return AppScreen(
      header: const ScreenHeader(title: 'Pengaturan'),
      children: [
        const SectionHeader('Akun'),
        MenuCard(
          children: [
            // kode verifikasi dikirim ke email, sama seperti lupa kata sandi
            MenuRow(icon: Feather.lock, label: 'Ubah kata sandi', onTap: () => open('/lupa-sandi')),
            const MenuRow(icon: Feather.globe, label: 'Bahasa', value: 'Bahasa Indonesia'),
            MenuRow(
              icon: Feather.creditCard,
              label: role == UserRole.parent ? 'Metode pembayaran' : 'Rekening pencairan',
              onTap: () => open('/metode-pembayaran'),
            ),
          ],
        ),
        const SectionHeader('Notifikasi'),
        const _NotificationSettings(),
        const SectionHeader('Privasi & Keamanan'),
        MenuCard(
          children: [
            MenuRow(
              icon: Feather.shield,
              label: 'Kebijakan Privasi',
              onTap: () => open('/legal/privacy'),
            ),
            MenuRow(
              icon: Feather.fileText,
              label: 'Syarat & Ketentuan',
              onTap: () => open('/legal/terms'),
            ),
          ],
        ),
        const SectionHeader('Lainnya'),
        MenuCard(
          children: [
            if (role != UserRole.psychologist) ...[
              MenuRow(icon: Mci.crown, label: 'Dubidu Plus', onTap: () => open('/plus')),
              MenuRow(icon: Feather.gift, label: 'Doobie Rewards', onTap: () => open('/rewards')),
            ],
            MenuRow(
              icon: Feather.fileText,
              label: 'Riwayat Transaksi',
              onTap: () => open('/riwayat-transaksi'),
            ),
            MenuRow(
              icon: Feather.helpCircle,
              label: 'Pusat Bantuan',
              onTap: () => open('/bantuan'),
            ),
            const MenuRow(icon: Feather.info, label: 'Versi aplikasi', value: _version),
            MenuRow(
              icon: Feather.logOut,
              label: 'Keluar',
              destructive: true,
              onTap: () => _signOut(context, ref),
            ),
            MenuRow(
              icon: Feather.trash2,
              label: 'Hapus akun',
              destructive: true,
              onTap: () => _deleteAccount(context, ref),
            ),
          ],
        ),
      ],
    );
  }
}

class _NotificationSettings extends ConsumerWidget {
  const _NotificationSettings();

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    NotificationSetting setting,
    bool on,
  ) async {
    try {
      await ref.read(settingsProvider.notifier).toggle(setting, on: on);
    } on Exception catch (error) {
      if (context.mounted) {
        await showAlert(context, 'Pengaturan belum tersimpan', errorMessage(error));
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final values = settings.value;
    return MenuCard(
      children: [
        for (final (setting, label, hint) in _notifications)
          MergeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(
                spacing: 14,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(label, style: AppFonts.bodyBold(15)),
                        AppText(hint, variant: AppTextVariant.caption),
                      ],
                    ),
                  ),
                  Switch(
                    value: values?[setting] ?? false,
                    onChanged: values == null ? null : (on) => _toggle(context, ref, setting, on),
                    activeTrackColor: AppColors.primary,
                    inactiveTrackColor: AppColors.disabled,
                    thumbColor: const WidgetStatePropertyAll(Colors.white),
                    trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
                  ),
                ],
              ),
            ),
          ),
        if (settings.hasError && !settings.isLoading)
          MenuRow(
            icon: Feather.refreshCw,
            label: 'Belum bisa dimuat. Coba lagi',
            onTap: () => ref.invalidate(settingsProvider),
          ),
      ],
    );
  }
}
