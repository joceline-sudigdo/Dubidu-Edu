import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/child.dart';
import '../../models/engagement.dart';
import '../../models/plus.dart';
import '../../models/tone.dart';
import '../../services/account.dart';
import '../../services/engagements.dart';
import '../../services/parent_home.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/menu_card.dart';
import '../../widgets/pill.dart';
import '../../widgets/points_card.dart';
import '../../widgets/tappable.dart';
import '../parent/add_child.dart';
import 'edit_account.dart';

const _menu = [
  ('Laporan Observasi Psikolog', Feather.clipboard, '/observasi'),
  ('Postingan Tersimpan', Feather.bookmark, '/tersimpan'),
  ('Pengaturan Akun', Feather.settings, '/pengaturan'),
  ('Metode Pembayaran', Feather.creditCard, '/metode-pembayaran'),
  ('Riwayat Transaksi', Feather.fileText, '/riwayat-transaksi'),
  ('Privasi & Keamanan', Feather.shield, '/pengaturan'),
  ('Pusat Bantuan', Feather.helpCircle, '/bantuan'),
];

/// Profil orang tua.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  bool _uploading = false;

  Future<void> _changePhoto() => editPhoto(
    context,
    ref,
    onUploading: (uploading) {
      if (mounted) setState(() => _uploading = uploading);
    },
  );

  Future<void> _editAccount() async {
    final edit = await showOptions<Future<void> Function()>(
      context,
      title: 'Edit informasi akun',
      options: [
        SheetOption(
          value: () => editContact(context, ref, ContactKind.email),
          label: 'Ubah email',
          icon: Feather.mail,
        ),
        SheetOption(
          value: () => editContact(context, ref, ContactKind.phone),
          label: 'Ubah nomor HP',
          icon: Feather.phone,
        ),
        SheetOption(
          value: () => editDomicile(context, ref),
          label: 'Ubah domisili',
          icon: Feather.mapPin,
        ),
      ],
    );
    if (mounted) await edit?.call();
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Profil');
    final account = ref.watch(accountProvider);
    final home = ref.watch(parentHomeProvider);
    final session = ref.watch(sessionProvider);
    // dimuat ulang diam-diam setiap ada perubahan, jadi nilai sebelumnya tetap tampil
    final info = account.value;
    final data = home.value;
    if (session == null || info == null || data == null) {
      final loading = account.isLoading || home.isLoading;
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: loading ? null : account.error ?? home.error,
            onRetry: () => ref
              ..invalidate(accountProvider)
              ..invalidate(parentHomeProvider),
          ),
        ],
      );
    }

    final active = [
      for (final engagement in ref.watch(engagementsProvider).value ?? const <Engagement>[])
        if (engagement.status == EngagementStatus.active) engagement,
    ];
    return AppScreen(
      header: header,
      children: [
        _Hero(
          session: session,
          children: data.children,
          identityOnFile: info.identityOnFile,
          uploading: _uploading,
          onChangePhoto: _changePhoto,
        ),
        const PointsCard(),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              for (final (value, label) in [
                (data.children.length, 'Anak Terdaftar'),
                (info.sessionsDone, 'Sesi Selesai'),
                (data.teachers.length, 'Teacher Aktif'),
              ])
                Expanded(
                  child: _Stat(value: value, label: label),
                ),
            ],
          ),
        ),
        SectionHeader(
          'Anak Saya',
          right: _HeaderLink(
            'Tambah',
            icon: Feather.plus,
            onTap: () => startAddChild(context, ref),
          ),
        ),
        if (data.children.isEmpty)
          const AppText('Belum ada anak yang terdaftar.', variant: AppTextVariant.caption),
        for (final child in data.children)
          _ChildCard(
            child,
            teacher: active
                .where((engagement) => engagement.childId == child.id)
                .firstOrNull
                ?.teacherName,
          ),
        SectionHeader('Informasi Akun', right: _HeaderLink('Edit', onTap: _editAccount)),
        MenuCard(
          children: [
            _InfoRow(
              icon: Feather.mail,
              label: 'Email',
              value: session.email ?? '-',
              onTap: () => editContact(context, ref, ContactKind.email),
            ),
            _InfoRow(
              icon: Feather.phone,
              label: 'Nomor HP',
              value: session.phone ?? '-',
              onTap: () => editContact(context, ref, ContactKind.phone),
            ),
            _InfoRow(
              icon: Feather.calendar,
              label: 'Bergabung',
              value: 'Sejak ${monthName(info.joined)} ${info.joined.year}',
            ),
          ],
        ),
        const SectionHeader('Langganan'),
        _PlanCard(info.plus),
        MenuCard(
          children: [
            for (final (label, icon, path) in _menu)
              MenuRow(icon: icon, label: label, onTap: () => context.push(path)),
          ],
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.session,
    required this.children,
    required this.identityOnFile,
    required this.uploading,
    required this.onChangePhoto,
  });

  final Session session;
  final List<Child> children;
  final bool identityOnFile;
  final bool uploading;
  final VoidCallback onChangePhoto;

  static const _photoSize = 96.0;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 44),
          child: ClayCard.tone(
            Tone.blue,
            padding: const EdgeInsets.fromLTRB(18, 64, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                AppText(
                  session.name,
                  style: AppFonts.heading(26, height: 34, color: AppColors.primaryDark),
                ),
                if (children.isNotEmpty)
                  AppText(
                    'Orang tua dari ${children.map((child) => child.name).join(', ')}',
                    color: AppColors.textSecondary,
                  ),
                Row(
                  spacing: 6,
                  children: [
                    const Icon(Feather.mapPin, size: 14, color: AppColors.textSecondary),
                    Expanded(
                      child: AppText(
                        session.domicile ?? 'Domisili belum diisi',
                        variant: AppTextVariant.caption,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 20,
          child: SizedBox.square(
            dimension: _photoSize,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Avatar(
                  name: session.name,
                  url: session.avatarUrl,
                  size: _photoSize,
                  ring: Colors.white,
                  viewable: true,
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Tappable(
                    label: 'Ubah foto',
                    onTap: uploading ? null : onChangePhoto,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                      ),
                      child: uploading
                          ? const Padding(
                              padding: EdgeInsets.all(7),
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Feather.edit2, size: 14, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (identityOnFile)
          Positioned(
            top: 28,
            left: 130,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                boxShadow: AppShadow.soft,
              ),
              child: Row(
                spacing: 4,
                children: [
                  const Icon(Mci.checkDecagram, size: 16, color: AppColors.primary),
                  AppText('Terverifikasi', style: AppFonts.bodyBold(14)),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) => ClayCard(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 18),
    child: MergeSemantics(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 4,
        children: [
          AppText('$value', style: AppFonts.heading(26, height: 32, color: AppColors.primaryDark)),
          AppText(label, textAlign: TextAlign.center, variant: AppTextVariant.caption),
        ],
      ),
    ),
  );
}

class _HeaderLink extends StatelessWidget {
  const _HeaderLink(this.label, {required this.onTap, this.icon});

  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    borderRadius: BorderRadius.circular(8),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 4, 4),
      child: Row(
        spacing: 5,
        children: [
          if (icon != null) Icon(icon, size: 16, color: AppColors.primary),
          AppText(label, variant: AppTextVariant.link),
        ],
      ),
    ),
  );
}

class _ChildCard extends StatelessWidget {
  const _ChildCard(this.child, {required this.teacher});

  final Child child;
  final String? teacher;

  @override
  Widget build(BuildContext context) => ClayCard(
    padding: const EdgeInsets.all(14),
    onTap: () => context.push('/report-card'),
    child: Row(
      spacing: 12,
      children: [
        BearAvatar(gender: child.gender),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                spacing: 6,
                children: [
                  Flexible(
                    child: AppText(child.fullName, style: AppFonts.bodyBold(16, height: 22)),
                  ),
                  Pill(child.grade, tone: Tone.blue),
                ],
              ),
              AppText(child.condition, variant: AppTextVariant.caption, color: AppColors.primary),
              AppText(
                teacher == null ? 'Belum ada pendamping' : 'Didampingi ${withoutTitle(teacher!)}',
                variant: AppTextVariant.caption,
              ),
            ],
          ),
        ),
        const Icon(Feather.chevronRight, size: 20, color: AppColors.textSecondary),
      ],
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label, required this.value, this.onTap});

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        spacing: 12,
        children: [
          Icon(icon, size: 18, color: AppColors.primary),
          AppText(label, color: AppColors.textSecondary),
          Expanded(
            // alamat email panjang mengecil, bukan terpotong
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: AppText(value, style: AppFonts.bodyBold(15)),
            ),
          ),
          if (onTap != null) const Icon(Feather.edit2, size: 14, color: AppColors.textSecondary),
        ],
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return Tappable(onTap: onTap, borderRadius: BorderRadius.circular(8), child: row);
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard(this.plus);

  /// `null` = paket gratis.
  final PlusPeriod? plus;

  @override
  Widget build(BuildContext context) {
    final active = plus != null;
    return ClayCard.tone(
      Tone.yellow,
      padding: const EdgeInsets.all(16),
      child: Row(
        spacing: 12,
        children: [
          const CircleAvatar(
            radius: 23,
            backgroundColor: AppColors.yellow,
            child: Icon(Mci.crown, size: 22, color: AppColors.yellowDark),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    AppText(
                      active ? 'Dubidu Plus' : 'Paket Gratis',
                      style: AppFonts.headingSemiBold(16),
                    ),
                    if (active)
                      Pill(
                        plus == PlusPeriod.yearly ? 'Tahunan' : 'Bulanan',
                        tone: Tone.green,
                        solid: true,
                      ),
                  ],
                ),
                AppText(
                  active
                      ? 'Skip tanpa batas & diskon psikolog 20% aktif'
                      : 'Upgrade untuk skip tanpa batas & diskon psikolog',
                  variant: AppTextVariant.caption,
                  color: AppColors.text,
                ),
              ],
            ),
          ),
          Pill(
            active ? 'Kelola' : 'Upgrade',
            large: true,
            tone: Tone.yellow,
            background: active ? Colors.white : AppColors.yellow,
            onTap: () => context.push('/plus'),
          ),
        ],
      ),
    );
  }
}
