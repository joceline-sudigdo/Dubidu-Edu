import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/engagement.dart';
import '../../models/tone.dart';
import '../../services/engagements.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/arrow_link.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/engagement_progress.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/segmented.dart';
import '../../widgets/tappable.dart';

/// Tab Riwayat shadow teacher: anak yang diasuh dan pengajuan.
class TeacherHistoryScreen extends ConsumerStatefulWidget {
  const TeacherHistoryScreen({super.key});

  @override
  ConsumerState<TeacherHistoryScreen> createState() => _TeacherHistoryScreenState();
}

class _TeacherHistoryScreenState extends ConsumerState<TeacherHistoryScreen> {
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
            labels: ['Diasuh${count(active)}', 'Pengajuan${count(offers)}'],
            index: _tab,
            onChanged: (tab) => setState(() => _tab = tab),
          ),
          ...switch (_tab) {
            0 when active == null => [_loading(engagements)],
            0 when active!.isEmpty => _empty(
              'Belum ada anak yang diasuh',
              'Anak dampinganmu muncul di sini setelah kontrak disetujui orang tua.',
            ),
            0 => [for (final engagement in active!) _StudentCard(engagement)],
            _ when offers == null => [_loading(applications)],
            _ when offers.isEmpty => _empty(
              'Belum ada pengajuan',
              'Ajukan diri ke anak yang membutuhkan pendamping, riwayatnya tampil di sini.',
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
      title: 'Cari Anak',
      leading: const Icon(Feather.search, size: 20, color: Colors.white),
      onPressed: () => context.push('/teacher/cari-anak'),
    ),
  ];
}

class _StudentCard extends StatelessWidget {
  const _StudentCard(this.engagement);

  final Engagement engagement;

  @override
  Widget build(BuildContext context) {
    final Engagement(:childName, :childAge, :parentName) = engagement;
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Tappable(
            onTap: () => context.push('/teacher/anak/${engagement.childId}'),
            child: Row(
              spacing: 14,
              children: [
                BearAvatar(gender: engagement.childGender, size: 68),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      AppText(
                        childAge == null ? childName : '$childName · $childAge tahun',
                        style: AppFonts.bodyBold(17),
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final tag in engagement.tags)
                            Pill(tag.label, tone: tag.tone, solid: true),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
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
                InfoLine(icon: Feather.user, label: 'Ortu: ', value: parentName),
                InfoLine(
                  icon: Feather.calendar,
                  label: 'Sesi berikutnya: ',
                  value: engagement.nextSession ?? 'Belum dijadwalkan',
                ),
                InfoLine(
                  icon: Feather.checkCircle,
                  value: '${engagement.done} dari ${engagement.total} sesi',
                  suffix: ' selesai (${engagement.phase})',
                ),
              ],
            ),
          ),
          EngagementFooter(engagement, partner: parentName),
        ],
      ),
    );
  }
}

class _ApplicationRow extends StatelessWidget {
  const _ApplicationRow(this.application, {required this.onShowActive});

  final Application application;
  final VoidCallback onShowActive;

  @override
  Widget build(BuildContext context) {
    final Application(:id, :status, :childId, :childName, :childAge) = application;
    final (action, onTap) = switch (status) {
      ApplicationStatus.accepted => ('Lihat di Sedang Diasuh', onShowActive),
      ApplicationStatus.pending when application.awaitsTeacher => (
        'Jawab Permintaan',
        () => context.push('/teacher/permintaan/$id'),
      ),
      ApplicationStatus.pending => (
        'Lihat Profil Anak',
        () => context.push('/teacher/anak/$childId'),
      ),
      ApplicationStatus.rejected ||
      ApplicationStatus.cancelled => ('Cari Anak Lain', () => context.push('/teacher/cari-anak')),
    };
    final info = [
      ?application.childGrade,
      ?application.childCondition,
    ].where((text) => text != '-').join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          BearAvatar(gender: application.childGender, size: 56),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Expanded(
                      child: AppText(
                        childAge == null ? childName : '$childName · $childAge tahun',
                        maxLines: 1,
                        style: AppFonts.heading(16, height: 22),
                      ),
                    ),
                    Pill(status.label, tone: status.tone, solid: status.tone != Tone.gray),
                  ],
                ),
                if (info.isNotEmpty)
                  AppText(info, variant: AppTextVariant.caption, color: AppColors.primary),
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
