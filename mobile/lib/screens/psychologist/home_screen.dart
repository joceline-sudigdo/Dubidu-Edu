import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/applicant.dart';
import '../../models/consult_session.dart';
import '../../models/tone.dart';
import '../../services/applicants.dart';
import '../../services/consult_sessions.dart';
import '../../services/my_psychologist.dart';
import '../../services/notifications.dart';
import '../../services/payouts.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/home_greeting.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/primary_button.dart';
import '../account/profile_parts.dart';
import 'session_card.dart';

/// Beranda psikolog.
class PsychologistHomeScreen extends ConsumerWidget {
  const PsychologistHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(consultSessionsProvider);
    final sessions = async.value;
    return OnVisible(
      onVisible: () => ref
        ..invalidate(consultSessionsProvider)
        ..invalidate(applicantsProvider)
        ..invalidate(unreadProvider),
      child: AppScreen(
        children: [
          HomeGreeting(
            name: ref.watch(myPsychologistProvider).value?.nickname,
            subtitle: 'Siap membantu anak-anak hari ini?',
            verified: true, // akun psikolog dibuat oleh tim Dubidu
            unread: (ref.watch(unreadProvider).value ?? 0) > 0,
            profilePath: '/psikolog/profil',
          ),
          SectionHeader(
            'Konsultasi Hari Ini',
            right: HeaderLink('Lihat Jadwal', onTap: () => context.go('/psikolog/jadwal')),
          ),
          if (sessions == null)
            LoadState(
              error: async.isLoading ? null : async.error,
              onRetry: () => ref.invalidate(consultSessionsProvider),
            )
          else
            ..._buildToday(sessions, clock.now()),
          if (ref.watch(applicantsProvider).value case final applicants?) _VerifyCard(applicants),
          const _TipsCard(),
          if (sessions != null) _Stats(sessions),
        ],
      ),
    );
  }

  static List<Widget> _buildToday(List<ConsultSession> sessions, DateTime now) {
    final today = [
      for (final session in sessions)
        if (session.isToday(now)) session,
    ]..sort((a, b) => a.start.compareTo(b.start));
    // satu tombol saja, untuk sesi terdekat yang belum tuntas
    final next = today.where((session) => !session.completed).firstOrNull;
    return [
      if (today.isEmpty)
        const ClayCard(
          child: Row(
            spacing: 14,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: AppColors.primarySoft,
                child: Icon(Feather.coffee, size: 20, color: AppColors.primary),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText('Belum ada konsultasi hari ini'),
                    AppText(
                      'Buka slot jadwal supaya orang tua bisa memesan sesi.',
                      variant: AppTextVariant.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      for (final session in today)
        SessionCard(session, key: ValueKey(session.id), showAction: session == next),
    ];
  }
}

class _VerifyCard extends StatelessWidget {
  const _VerifyCard(this.applicants);

  final List<Applicant> applicants;

  @override
  Widget build(BuildContext context) {
    final waiting = [
      for (final applicant in applicants)
        if (applicant.result == null) applicant,
    ];
    return ClayCard.tone(
      Tone.blue,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            children: [
              Expanded(
                child: AppText(
                  waiting.isEmpty
                      ? 'Semua pengajuan sudah ditinjau'
                      : '${waiting.length} shadow teacher menunggu verifikasi',
                  style: AppFonts.heading(17, height: 24),
                ),
              ),
              if (waiting.isNotEmpty) _Faces(waiting),
            ],
          ),
          const AppText(
            'Tinjau dokumen & interview, lalu beri status Verified atau catatan perbaikan.',
            variant: AppTextVariant.caption,
            color: AppColors.text,
          ),
          PrimaryButton(
            title: waiting.isEmpty ? 'Lihat Riwayat' : 'Tinjau Sekarang',
            height: 48,
            leading: const Icon(Mci.shieldCheckOutline, size: 20, color: Colors.white),
            onPressed: () => context.go('/psikolog/verifikasi'),
          ),
        ],
      ),
    );
  }
}

/// Dua wajah pertama yang bertumpuk, sisanya "+N".
class _Faces extends StatelessWidget {
  const _Faces(this.applicants);

  final List<Applicant> applicants;

  static const _size = 36.0;
  static const _step = 24.0;

  @override
  Widget build(BuildContext context) {
    final shown = applicants.take(2).toList();
    final more = applicants.length - shown.length;
    final circles = [
      for (final applicant in shown) Avatar(name: applicant.name, size: _size, ring: Colors.white),
      if (more > 0)
        CircleAvatar(
          radius: _size / 2,
          backgroundColor: AppColors.primary,
          child: AppText('+$more', style: AppFonts.bodyBold(12, color: Colors.white)),
        ),
    ];
    return ExcludeSemantics(
      child: SizedBox(
        width: _size + _step * (circles.length - 1),
        height: _size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (index, circle) in circles.indexed)
              Positioned(left: index * _step, top: 0, width: _size, height: _size, child: circle),
          ],
        ),
      ),
    );
  }
}

class _TipsCard extends StatelessWidget {
  const _TipsCard();

  @override
  Widget build(BuildContext context) => ClayCard.tone(
    Tone.green,
    onTap: () => context.go('/psikolog/komunitas'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        AppText('Bagikan tips ke orang tua', style: AppFonts.heading(17, height: 24)),
        const AppText(
          'Satu tips singkat darimu di Komunitas bisa menenangkan banyak orang tua minggu ini.',
          variant: AppTextVariant.caption,
          color: AppColors.text,
        ),
        Row(
          spacing: 5,
          children: [
            AppText('Buka Komunitas', style: AppFonts.bodyBold(14, color: AppColors.green)),
            const Icon(Feather.arrowRight, size: 14, color: AppColors.green),
          ],
        ),
      ],
    ),
  );
}

class _Stats extends ConsumerWidget {
  const _Stats(this.sessions);

  final List<ConsultSession> sessions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(payoutBalanceProvider).value;
    final reviewed = ref
        .watch(applicantsProvider)
        .value
        ?.where((applicant) => applicant.result != null)
        .length;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Expanded(
            child: _StatCard(
              label: 'Konsultasi',
              value: '${sessionsInMonth(sessions, clock.now())}',
              note: 'bulan ini',
              onTap: () => context.go('/psikolog/jadwal'),
            ),
          ),
          Expanded(
            child: _StatCard(
              label: 'Total pendapatan',
              value: balance == null ? '–' : formatRupiahShort(balance.earned),
              note: reviewed == null ? '' : '$reviewed verifikasi selesai',
              onTap: () => context.push('/pencairan'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.note,
    required this.onTap,
  });

  final String label;
  final String value;
  final String note;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ClayCard(
    padding: const EdgeInsets.all(14),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        AppText(label, variant: AppTextVariant.caption),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: AppText(
            value,
            style: AppFonts.heading(24, height: 32, color: AppColors.primaryDark),
          ),
        ),
        AppText(note, style: AppFonts.bodyBold(12, color: AppColors.green)),
      ],
    ),
  );
}
