import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/applicant.dart';
import '../../models/tone.dart';
import '../../services/applicants.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/segmented.dart';

/// Tab Verifikasi: pendaftar shadow teacher yang ditinjau psikolog.
class VerificationScreen extends ConsumerStatefulWidget {
  const VerificationScreen({super.key});

  @override
  ConsumerState<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends ConsumerState<VerificationScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(applicantsProvider);
    final applicants = async.value;
    return OnVisible(
      onVisible: () => ref.invalidate(applicantsProvider),
      child: AppScreen(
        children: [
          const TabTitle('Verifikasi'),
          if (applicants == null)
            LoadState(
              error: async.isLoading ? null : async.error,
              onRetry: () => ref.invalidate(applicantsProvider),
            )
          else
            ..._buildList(applicants),
        ],
      ),
    );
  }

  List<Widget> _buildList(List<Applicant> applicants) {
    final waiting = [
      for (final applicant in applicants)
        if (applicant.result == null) applicant,
    ];
    final done = [
      for (final applicant in applicants)
        if (applicant.result != null) applicant,
    ];
    final shown = _tab == 0 ? waiting : done;
    return [
      Segmented(
        labels: ['Menunggu (${waiting.length})', 'Selesai (${done.length})'],
        index: _tab,
        onChanged: (tab) => setState(() => _tab = tab),
      ),
      if (shown.isEmpty)
        _tab == 0
            ? const EmptyState(
                title: 'Semua sudah ditinjau',
                subtitle: 'Pengajuan shadow teacher baru akan muncul di sini.',
              )
            : const EmptyState(
                title: 'Belum ada yang selesai',
                subtitle: 'Shadow teacher yang sudah kamu tinjau akan muncul di sini.',
              ),
      for (final applicant in shown) _ApplicantCard(applicant, key: ValueKey(applicant.id)),
    ];
  }
}

class _ApplicantCard extends StatelessWidget {
  const _ApplicantCard(this.applicant, {super.key});

  final Applicant applicant;

  @override
  Widget build(BuildContext context) {
    final Applicant(:documents, :uploaded, :result) = applicant;
    void open() => context.push('/psikolog/tinjau/${applicant.id}');
    return ClayCard(
      onTap: open,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            children: [
              Avatar(name: applicant.name, size: 64),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    AppText(applicant.name, style: AppFonts.headingSemiBold(17)),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Pill(applicant.education, tone: Tone.blue, solid: true),
                        Pill(applicant.experience, tone: Tone.blue),
                        Pill(applicant.registered, tone: Tone.yellow),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          _Line(Mci.accountHeartOutline, applicant.focus),
          _Line(
            Mci.calendarMonthOutline,
            'Interview: ${applicant.interview ?? 'Belum dijadwalkan'}',
          ),
          if (documents.isNotEmpty)
            MergeSemantics(
              child: Column(
                spacing: 6,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AppText(
                          'Dokumen $uploaded/${documents.length}',
                          variant: AppTextVariant.caption,
                        ),
                      ),
                      AppText(
                        '${(uploaded / documents.length * 100).round()}%',
                        style: AppFonts.bodyBold(13, color: AppColors.primary),
                      ),
                    ],
                  ),
                  LinearProgressIndicator(
                    value: uploaded / documents.length,
                    minHeight: 8,
                    color: AppColors.primary,
                    backgroundColor: AppColors.inputBackground,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
            ),
          if (result != null) VerdictBadge(result),
          if (result == null)
            PrimaryButton(title: 'Lihat Detail', height: 48, onPressed: open)
          else
            SoftButton(title: 'Lihat Detail', color: AppColors.primary, onTap: open),
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text);

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      Icon(icon, size: 18, color: AppColors.primary),
      Expanded(child: AppText(text, style: AppFonts.body(14))),
    ],
  );
}

extension VerdictStyle on Verdict {
  Tone get tone => switch (this) {
    Verdict.verified => Tone.blue,
    Verdict.revision => Tone.yellow,
    Verdict.rejected => Tone.red,
  };

  IconData get icon => switch (this) {
    Verdict.verified => Mci.checkDecagram,
    Verdict.revision => Mci.alertCircle,
    Verdict.rejected => Mci.closeCircle,
  };
}

class VerdictBadge extends StatelessWidget {
  const VerdictBadge(this.result, {super.key});

  final Assessment result;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Pill(result.verdict.label, tone: result.verdict.tone, icon: result.verdict.icon),
      if (result.issues.isNotEmpty)
        AppText('${result.issues.length} catatan', variant: AppTextVariant.caption),
    ],
  );
}
