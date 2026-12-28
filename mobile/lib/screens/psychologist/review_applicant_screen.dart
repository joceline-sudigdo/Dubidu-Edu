import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/applicant.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/applicants.dart';
import '../../services/open_url.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/avatar.dart';
import '../../widgets/choice_chip.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/image_viewer.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/tappable.dart';
import '../account/profile_parts.dart';
import '../chat/schedule_composer.dart';
import 'verification_screen.dart';

/// Tinjau satu pendaftar shadow teacher: dokumen, interview, lalu rekomendasinya.
class ReviewApplicantScreen extends ConsumerStatefulWidget {
  const ReviewApplicantScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<ReviewApplicantScreen> createState() => _ReviewApplicantScreenState();
}

class _ReviewApplicantScreenState extends ConsumerState<ReviewApplicantScreen> {
  final _note = TextEditingController();

  /// `null` = belum diubah: dokumen yang belum diunggah sudah tercatat.
  Set<String>? _edited;
  bool _busy = false;

  ApplicantsNotifier get _applicants => ref.read(applicantsProvider.notifier);

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Set<String> _issues(Applicant applicant) =>
      _edited ??
      {
        for (final document in applicant.documents)
          if (!document.uploaded) document.issue,
      };

  void _toggle(Applicant applicant, String issue) => setState(() {
    final issues = {..._issues(applicant)};
    if (!issues.remove(issue)) issues.add(issue);
    _edited = issues;
  });

  Future<void> _openDocument(ApplicantDocument document) async {
    final url = document.url;
    if (url == null) {
      return showAlert(context, document.label, 'Dokumen ini belum diunggah pendaftar.');
    }
    if (!document.isPdf) {
      return showImages(context, [NetworkImage(url)], captions: [document.label]);
    }
    if (!await openUrl(ref, Uri.parse(url)) && mounted) {
      await showAlert(context, 'Dokumen belum bisa dibuka', 'Tidak ada aplikasi pembuka PDF.');
    }
  }

  /// `true` kalau tersimpan.
  Future<bool> _save(Future<void> Function() action, String failed) async {
    setState(() => _busy = true);
    try {
      await action();
      return true;
    } on Exception catch (error) {
      if (mounted) {
        setState(() => _busy = false);
        await showAlert(context, failed, errorMessage(error));
      }
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _schedule(Applicant applicant) async {
    final schedule = await showInterviewComposer(context);
    if (schedule == null || !mounted) return;
    final saved = await _save(
      () => _applicants.scheduleInterview(applicant.id, schedule),
      'Jadwal belum tersimpan',
    );
    if (!saved || !mounted) return;
    await showAlert(
      context,
      'Jadwal tersimpan',
      'Undangan interview dikirim ke ${applicant.name}.',
      kind: AlertKind.success,
    );
  }

  Future<void> _assess(Applicant applicant, Verdict verdict) async {
    final issues = _issues(applicant).toList();
    final note = _note.text.trim();
    if (verdict == Verdict.revision && issues.isEmpty) {
      return showAlert(
        context,
        'Pilih kekurangannya',
        'Tandai minimal satu hal yang perlu diperbaiki pendaftar.',
      );
    }
    if (verdict == Verdict.rejected && note.isEmpty) {
      return showAlert(
        context,
        'Catatan wajib diisi',
        'Jelaskan alasan penolakannya di kolom catatan.',
      );
    }
    final name = applicant.name;
    final (title, message, confirm, done) = switch (verdict) {
      Verdict.verified => (
        'Verifikasi $name?',
        'Kamu merekomendasikan pendaftar ini siap mendampingi anak.',
        'Verifikasi',
        'Verifikasi terkirim',
      ),
      Verdict.revision => (
        'Minta perbaikan?',
        '${issues.length} catatan kekurangan akan dikirim.',
        'Kirim Catatan',
        'Catatan terkirim',
      ),
      Verdict.rejected => (
        'Tolak pengajuan $name?',
        'Catatanmu akan disertakan sebagai alasannya.',
        'Tolak',
        'Penolakan terkirim',
      ),
    };
    final yes = await showConfirm(
      context,
      title,
      '$message Keputusan akhir ada di tim Dubidu.',
      confirm: confirm,
      destructive: verdict == Verdict.rejected,
    );
    if (!yes || !mounted) return;
    final saved = await _save(
      () => _applicants.assess(applicant.id, (verdict: verdict, issues: issues, note: note)),
      'Tinjauan belum terkirim',
    );
    if (!saved || !mounted) return;
    await showAlert(
      context,
      done,
      'Rekomendasimu untuk $name sudah diterima tim Dubidu.',
      kind: AlertKind.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Tinjau Shadow Teacher');
    final async = ref.watch(applicantsProvider);
    final applicant = async.value?.where((applicant) => applicant.id == widget.id).firstOrNull;
    if (applicant == null) {
      return AppScreen(
        header: header,
        children: [
          if (async.hasValue && !async.isLoading)
            const EmptyState(
              title: 'Pengajuan tidak ditemukan',
              subtitle: 'Mungkin sudah diputuskan oleh tim Dubidu.',
            )
          else
            LoadState(
              error: async.isLoading ? null : async.error,
              onRetry: () => ref.invalidate(applicantsProvider),
            ),
        ],
      );
    }

    final result = applicant.result;
    final issues = _issues(applicant);
    return AppScreen(
      header: header,
      children: [
        _Hero(applicant),
        const SectionHeader('Dokumen'),
        ClayCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: Column(
            children: [
              for (final (index, document) in applicant.documents.indexed) ...[
                if (index > 0) const Divider(height: 1, color: AppColors.border),
                _DocumentRow(
                  document,
                  flagged: issues.contains(document.issue),
                  onOpen: () => _openDocument(document),
                  onFlag: result == null ? () => _toggle(applicant, document.issue) : null,
                ),
              ],
            ],
          ),
        ),
        SectionHeader(
          'Interview',
          right: result == null
              ? HeaderLink(
                  applicant.interview == null ? 'Atur' : 'Ubah',
                  onTap: () {
                    if (!_busy) _schedule(applicant);
                  },
                )
              : null,
        ),
        ClayCard(
          child: Row(
            spacing: 12,
            children: [
              const Icon(Mci.calendarMonthOutline, size: 24, color: AppColors.primary),
              Expanded(child: AppText(applicant.interview ?? 'Belum dijadwalkan')),
            ],
          ),
        ),
        if (result != null) _Result(result) else ..._buildForm(applicant, issues),
      ],
    );
  }

  List<Widget> _buildForm(Applicant applicant, Set<String> issues) => [
    const SectionHeader('Catatan Kekurangan'),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final issue in [
          for (final document in applicant.documents) document.issue,
          ...generalIssues,
        ])
          AppChoiceChip(
            label: issue,
            tag: true,
            selected: issues.contains(issue),
            onTap: () => _toggle(applicant, issue),
          ),
      ],
    ),
    AppTextField(
      label: 'Catatan untuk pendaftar',
      hint: '(wajib kalau menolak)',
      controller: _note,
      placeholder: 'Contoh: komunikatif, paham strategi visual; perlu pelatihan sensori integrasi.',
      multiline: true,
      maxLength: 1000,
      textCapitalization: TextCapitalization.sentences,
    ),
    PrimaryButton(
      title: _busy
          ? 'Menyimpan…'
          : issues.isEmpty
          ? 'Verifikasi'
          : 'Verifikasi + Kirim Catatan',
      leading: const Icon(Mci.checkDecagram, size: 20, color: Colors.white),
      onPressed: _busy ? null : () => _assess(applicant, Verdict.verified),
    ),
    SoftButton(
      title: 'Minta Perbaikan Dulu',
      icon: Feather.edit3,
      color: AppColors.yellowDark,
      onTap: _busy ? null : () => _assess(applicant, Verdict.revision),
    ),
    SoftButton(
      title: 'Tolak Pengajuan',
      icon: Feather.x,
      color: AppColors.red,
      onTap: _busy ? null : () => _assess(applicant, Verdict.rejected),
    ),
  ];
}

class _Hero extends StatelessWidget {
  const _Hero(this.applicant);

  final Applicant applicant;

  @override
  Widget build(BuildContext context) => ClayCard.tone(
    Tone.blue,
    child: Column(
      spacing: 10,
      children: [
        Avatar(name: applicant.name, size: 88, ring: Colors.white),
        AppText(
          applicant.name,
          textAlign: TextAlign.center,
          style: AppFonts.heading(22, height: 30),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: [
            Pill(applicant.education, tone: Tone.blue, solid: true),
            Pill(applicant.experience, tone: Tone.blue, background: Colors.white),
            for (final skill in applicant.skills) Pill(skill, tone: Tone.yellow),
          ],
        ),
        if (applicant.about.isNotEmpty) AppText(applicant.about, textAlign: TextAlign.center),
      ],
    ),
  );
}

class _DocumentRow extends StatelessWidget {
  const _DocumentRow(
    this.document, {
    required this.flagged,
    required this.onOpen,
    required this.onFlag,
  });

  final ApplicantDocument document;

  /// Tercatat sebagai kekurangan.
  final bool flagged;
  final VoidCallback onOpen;

  /// `null` = sudah ditinjau.
  final VoidCallback? onFlag;

  @override
  Widget build(BuildContext context) {
    final tone = document.uploaded ? Tone.green : Tone.red;
    return Row(
      children: [
        Expanded(
          child: Tappable(
            onTap: onOpen,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                spacing: 12,
                children: [
                  CircleAvatar(
                    radius: 19,
                    backgroundColor: tone.background,
                    child: Icon(
                      document.uploaded ? Feather.fileText : Feather.x,
                      size: 18,
                      color: tone.foreground,
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(document.label, style: AppFonts.bodyBold(15)),
                        AppText(
                          document.uploaded ? 'Terunggah · ketuk untuk melihat' : 'Belum diunggah',
                          variant: AppTextVariant.caption,
                          color: document.uploaded ? null : AppColors.red,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (onFlag != null)
          Tappable(
            label: 'Tandai ${document.label} bermasalah',
            checked: flagged,
            onTap: onFlag,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(
                Feather.flag,
                size: 20,
                color: flagged ? AppColors.red : AppColors.textMuted,
              ),
            ),
          ),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  const _Result(this.result);

  final Assessment result;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 12,
    children: [
      const SectionHeader('Hasil Verifikasi'),
      ClayCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            VerdictBadge(result),
            for (final issue in result.issues)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 3),
                    child: Icon(Feather.alertCircle, size: 15, color: AppColors.yellowDark),
                  ),
                  Expanded(child: AppText(issue)),
                ],
              ),
            if (result.note.isNotEmpty) AppText('“${result.note}”'),
            const AppText(
              'Rekomendasimu sudah diterima. Keputusan akhir ada di tim Dubidu.',
              variant: AppTextVariant.caption,
            ),
          ],
        ),
      ),
    ],
  );
}
