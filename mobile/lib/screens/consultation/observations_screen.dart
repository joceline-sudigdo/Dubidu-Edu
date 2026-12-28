import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/consultation.dart';
import '../../models/tone.dart';
import '../../services/consultations.dart';
import '../../services/parent_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';

/// Laporan observasi psikolog untuk semua anak.
class ObservationsScreen extends ConsumerWidget {
  const ObservationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(observationsProvider);
    final read = ref.watch(readObservationsProvider);
    final reports = async.value;
    return AppScreen(
      header: const ScreenHeader(title: 'Laporan Observasi'),
      children: [
        const AppText(
          'Hasil sesi konsultasi dari psikolog mitra: temuan, rekomendasi, dan langkah selanjutnya '
          'untuk si kecil.',
          variant: AppTextVariant.caption,
        ),
        if (reports == null)
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () => ref.invalidate(observationsProvider),
          )
        else if (reports.isEmpty)
          const EmptyState(
            title: 'Belum ada laporan',
            subtitle: 'Laporan muncul di sini setelah sesi konsultasi psikolog selesai.',
          )
        else
          for (final report in reports) _ReportCard(report, isNew: !read.contains(report.id)),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard(this.report, {required this.isNew});

  final Observation report;
  final bool isNew;

  @override
  Widget build(BuildContext context) => ClayCard(
    onTap: () => context.push('/observasi/${report.id}'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Row(
          spacing: 12,
          children: [
            Avatar(name: report.psychologist, url: report.avatarUrl, size: 44),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    withoutTitle(report.psychologist),
                    maxLines: 1,
                    style: AppFonts.headingSemiBold(16),
                  ),
                  AppText('${report.date} · ${report.type.label}', variant: AppTextVariant.caption),
                ],
              ),
            ),
            if (isNew) const Pill('Baru', tone: Tone.red, solid: true),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            if (report.child case final child?) Pill('Untuk $child', tone: Tone.blue),
            if (report.recommendations.isNotEmpty)
              Pill(
                '${report.recommendations.length} rekomendasi',
                tone: Tone.green,
                icon: Mci.checkCircle,
              ),
          ],
        ),
        AppText(report.summary, maxLines: 3, style: AppFonts.body(14, height: 21)),
        Row(
          spacing: 5,
          children: [
            AppText('Baca laporan', style: AppFonts.bodyBold(14, color: AppColors.primary)),
            const Icon(Feather.arrowRight, size: 14, color: AppColors.primary),
          ],
        ),
      ],
    ),
  );
}
