import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/engagement.dart';
import '../../models/tone.dart';
import '../../services/engagements.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/arrow_link.dart';
import '../../widgets/avatar.dart';
import '../../widgets/chat_icon.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/engagement_progress.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/segmented.dart';
import '../../widgets/tappable.dart';

/// Tab Riwayat orang tua: pendampingan yang berjalan dan pengajuan.
class ParentHistoryScreen extends ConsumerStatefulWidget {
  const ParentHistoryScreen({super.key});

  @override
  ConsumerState<ParentHistoryScreen> createState() => _ParentHistoryScreenState();
}

class _ParentHistoryScreenState extends ConsumerState<ParentHistoryScreen> {
  int _tab = 0;

  void _refresh() => ref
    ..invalidate(engagementsProvider)
    ..invalidate(applicationsProvider);

  @override
  Widget build(BuildContext context) {
    final engagements = ref.watch(engagementsProvider);
    final applications = ref.watch(applicationsProvider);
    final active = engagements.value
        ?.where((engagement) => engagement.status == EngagementStatus.active)
        .toList();
    final offers = applications.value;
    String count(List<Object>? items) => items == null ? '' : ' (${items.length})';

    return OnVisible(
      onVisible: _refresh,
      child: AppScreen(
        children: [
          const TabTitle('Riwayat'),
          Segmented(
            labels: ['Didampingi${count(active)}', 'Pengajuan${count(offers)}'],
            index: _tab,
            onChanged: (tab) => setState(() => _tab = tab),
          ),
          ...switch (_tab) {
            0 when active == null => [_loading(engagements)],
            0 when active!.isEmpty => _empty(
              'Belum ada pendampingan aktif',
              'Shadow teacher yang mendampingi si kecil akan muncul di sini.',
            ),
            0 => [for (final engagement in active!) _EngagementCard(engagement)],
            _ when offers == null => [_loading(applications)],
            _ when offers.isEmpty => _empty(
              'Belum ada pengajuan',
              'Pengajuan dari shadow teacher dan penawaranmu tampil di sini.',
            ),
            _ => [
              ClayCard(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
                child: Column(
                  children: [
                    for (final (i, application) in offers.indexed) ...[
                      if (i > 0) const Divider(height: 1, color: AppColors.border),
                      _ApplicationRow(application, onShowActive: () => setState(() => _tab = 0)),
                    ],
                  ],
                ),
              ),
            ],
          },
        ],
      ),
    );
  }

  Widget _loading(AsyncValue<Object?> value) =>
      LoadState(error: value.isLoading ? null : value.error, onRetry: _refresh);

  List<Widget> _empty(String title, String subtitle) => [
    ClayCard(
      child: EmptyState(title: title, subtitle: subtitle),
    ),
    PrimaryButton(
      title: 'Cari Shadow Teacher',
      leading: const Icon(Feather.search, size: 20, color: Colors.white),
      onPressed: () => context.push('/cari-teacher'),
    ),
  ];
}

class _EngagementCard extends StatelessWidget {
  const _EngagementCard(this.engagement);

  final Engagement engagement;

  @override
  Widget build(BuildContext context) {
    final Engagement(:teacherName, :chatId) = engagement;
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            spacing: 14,
            children: [
              Avatar(
                name: teacherName,
                url: engagement.teacherAvatarUrl,
                size: 68,
                ring: Colors.white,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Row(
                      spacing: 4,
                      children: [
                        Flexible(
                          child: AppText(teacherName, maxLines: 1, style: AppFonts.bodyBold(17)),
                        ),
                        const Icon(Mci.checkDecagram, size: 17, color: AppColors.primary),
                      ],
                    ),
                    for (final tag in engagement.tags) Pill(tag.label, tone: tag.tone, solid: true),
                  ],
                ),
              ),
            ],
          ),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Column(
              spacing: 12,
              children: [
                _Info(icon: Feather.user, label: 'Anak: ', value: engagement.childName),
                _Info(
                  icon: Feather.calendar,
                  label: 'Sesi berikutnya: ',
                  value: engagement.nextSession ?? 'Belum dijadwalkan',
                ),
                _Info(
                  icon: Feather.checkCircle,
                  value: '${engagement.done} dari ${engagement.total} sesi',
                  suffix: ' selesai (${engagement.phase})',
                ),
              ],
            ),
          ),
          Row(
            children: [
              const Expanded(
                child: AppText('Progres Pendampingan', color: AppColors.textSecondary),
              ),
              AppText(
                engagement.progressLabel,
                style: AppFonts.bodyBold(16, color: AppColors.primary),
              ),
            ],
          ),
          EngagementProgress(engagement),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            spacing: 12,
            children: [
              if (chatId != null)
                Tappable(
                  label: 'Chat dengan $teacherName',
                  onTap: () => context.push('/chat/$chatId'),
                  borderRadius: BorderRadius.circular(26),
                  child: const CircleAvatar(
                    radius: 26,
                    backgroundColor: AppColors.yellow,
                    child: ChatIcon(size: 24, color: AppColors.text),
                  ),
                ),
              Flexible(
                child: ArrowLink(
                  'Lihat Detail Kontrak',
                  onTap: () => context.push('/kontrak/${engagement.id}'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.icon, required this.value, this.label = '', this.suffix = ''});

  final IconData icon;
  final String label;
  final String value;
  final String suffix;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 10,
    children: [
      CircleAvatar(
        radius: 15,
        backgroundColor: AppColors.primary,
        child: Icon(icon, size: 15, color: Colors.white),
      ),
      Expanded(
        child: Text.rich(
          TextSpan(
            text: label,
            style: AppFonts.body(15),
            children: [
              TextSpan(text: value, style: AppFonts.bodyBold(15)),
              TextSpan(text: suffix),
            ],
          ),
        ),
      ),
    ],
  );
}

class _ApplicationRow extends StatelessWidget {
  const _ApplicationRow(this.application, {required this.onShowActive});

  final Application application;
  final VoidCallback onShowActive;

  @override
  Widget build(BuildContext context) {
    final Application(:status, :teacherId) = application;
    final (action, onTap) = switch (status) {
      ApplicationStatus.accepted => ('Lihat di Sedang Didampingi', onShowActive),
      ApplicationStatus.pending => (
        'Lihat Profil Teacher',
        () => context.push('/profil-teacher/$teacherId'),
      ),
      ApplicationStatus.rejected ||
      ApplicationStatus.cancelled => ('Cari Teacher Lain', () => context.push('/cari-teacher')),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Avatar(name: application.teacherName, url: application.teacherAvatarUrl, size: 56),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: AppText(
                        withoutTitle(application.teacherName),
                        maxLines: 1,
                        style: AppFonts.heading(16, height: 22),
                      ),
                    ),
                    Pill(status.label, tone: status.tone, solid: status.tone != Tone.gray),
                  ],
                ),
                AppText(
                  '${application.specialty} · untuk ${application.childName}',
                  variant: AppTextVariant.caption,
                  color: AppColors.primary,
                ),
                AppText('Diajukan ${application.date}', variant: AppTextVariant.caption),
                const SizedBox(height: 4),
                ArrowLink(action, size: 14, onTap: onTap),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
