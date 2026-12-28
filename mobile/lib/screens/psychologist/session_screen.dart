import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/recommendations.dart';
import '../../models/consult_session.dart';
import '../../models/consultation.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/consult_sessions.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/avatar.dart';
import '../../widgets/choice_chip.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import '../consultation/consult_room.dart';
import '../teacher/child_screen.dart';

/// Detail konsultasi untuk psikolog: memulai sesi, lalu menulis hasil observasinya.
class SessionScreen extends ConsumerStatefulWidget {
  const SessionScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen> {
  static const _minLength = 5; // batas server

  final _observation = TextEditingController();
  final Set<String> _recommendations = {};

  /// Sedang membuka ruang, chat, atau mengirim hasil.
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // dibuka dari notifikasi booking baru: daftarnya bisa dimuat sebelum pesanan ini masuk
    final loaded = ref.read(consultSessionsProvider).value;
    if (loaded != null && !loaded.any((session) => session.id == widget.id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.invalidate(consultSessionsProvider);
      });
    }
  }

  @override
  void dispose() {
    _observation.dispose();
    super.dispose();
  }

  Future<T> _whileBusy<T>(Future<T> Function() action) async {
    setState(() => _busy = true);
    try {
      return await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start(ConsultSession session) async {
    final opened = await _whileBusy(() => openConsultRoom(context, ref, session));
    if (!opened || !mounted) return;
    final finished = await showConfirm(
      context,
      'Sesi sudah selesai?',
      'Tandai selesai untuk lanjut menulis hasil observasi.',
      confirm: 'Selesai',
      cancel: 'Belum',
    );
    if (finished && mounted) ref.read(finishedSessionsProvider.notifier).add(session.id);
  }

  Future<void> _finish(ConsultSession session) async {
    final yes = await showConfirm(
      context,
      'Tandai sesi selesai?',
      'Setelah itu kamu bisa menulis hasil observasinya.',
      confirm: 'Selesai',
      cancel: 'Belum',
    );
    if (yes && mounted) ref.read(finishedSessionsProvider.notifier).add(session.id);
  }

  Future<void> _chat(ConsultSession session) => _whileBusy(
    () => openConsultChat(context, ref, (thread) => thread.partnerId == session.parentId),
  );

  Future<void> _send(ConsultSession session) async {
    try {
      await _whileBusy(
        () => ref
            .read(consultSessionsProvider.notifier)
            .sendResult(
              session,
              observation: _observation.text.trim(),
              // urutannya mengikuti daftar pilihan
              recommendations: recommendationTitles.where(_recommendations.contains),
            ),
      );
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Laporan belum terkirim', errorMessage(error));
      return;
    }
    if (!mounted) return;
    await showAlert(
      context,
      'Laporan terkirim',
      'Hasil observasi ${session.childName} sudah dikirim ke ${session.parent}.',
      kind: AlertKind.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Detail Konsultasi');
    final async = ref.watch(consultSessionsProvider);
    final session = async.value?.where((session) => session.id == widget.id).firstOrNull;
    if (session == null) {
      return AppScreen(
        header: header,
        children: [
          if (async.hasValue && !async.isLoading)
            const EmptyState(
              title: 'Konsultasi tidak ditemukan',
              subtitle: 'Mungkin belum dibayar atau sudah dibatalkan.',
            )
          else
            LoadState(
              error: async.isLoading ? null : async.error,
              onRetry: () => ref.invalidate(consultSessionsProvider),
            ),
        ],
      );
    }

    final now = clock.now();
    final phase = session.phase(
      now,
      finished: ref.watch(finishedSessionsProvider).contains(session.id),
    );
    return AppScreen(
      header: header,
      footer: _buildFooter(session, phase, now),
      children: [
        _Hero(session),
        if (session.complaint case final complaint?) ...[
          const SectionHeader('Keluhan Orang Tua'),
          ClayCard.tone(
            Tone.yellow,
            child: AppText(
              '“$complaint”',
              style: AppFonts.body(15, height: 23).copyWith(fontStyle: FontStyle.italic),
            ),
          ),
        ],
        const SectionHeader('Jadwal'),
        DetailCard([
          (Feather.calendar, 'Tanggal', formatLongDate(session.startWib)),
          (Feather.clock, 'Jam', '${session.hours} WIB'),
          (session.type.icon, 'Cara konsultasi', session.type.label),
        ]),
        ...switch (phase) {
          SessionPhase.upcoming => [
            SoftButton(
              title: 'Chat Orang Tua',
              icon: Feather.messageCircle,
              color: AppColors.primary,
              onTap: _busy ? null : () => _chat(session),
            ),
            // sesi yang selesai lebih cepat, atau yang berjalan lewat chat
            if (session.started(now))
              SoftButton(
                title: 'Tandai Sesi Selesai',
                icon: Feather.checkCircle,
                color: AppColors.green,
                onTap: _busy ? null : () => _finish(session),
              ),
          ],
          SessionPhase.needsReport => _buildForm(),
          SessionPhase.done => _buildResult(session),
        },
      ],
    );
  }

  Widget? _buildFooter(ConsultSession session, SessionPhase phase, DateTime now) => switch (phase) {
    SessionPhase.upcoming => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (session.type != ConsultationType.chat && now.isBefore(session.opensAt))
          const AppText(
            'Ruang panggilan dibuka 15 menit sebelum jadwal.',
            textAlign: TextAlign.center,
            variant: AppTextVariant.caption,
          ),
        PrimaryButton(
          title: _busy
              ? 'Membuka…'
              : session.type == ConsultationType.chat
              ? 'Mulai lewat Chat'
              : 'Mulai ${session.type.label}',
          leading: Icon(session.type.icon, size: 20, color: Colors.white),
          onPressed: _busy
              ? null
              : () => session.type == ConsultationType.chat ? _chat(session) : _start(session),
        ),
      ],
    ),
    SessionPhase.needsReport => PrimaryButton(
      title: _busy ? 'Mengirim…' : 'Kirim ke Orang Tua',
      icon: Feather.send,
      onPressed: _busy || _recommendations.isEmpty || _observation.text.trim().length < _minLength
          ? null
          : () => _send(session),
    ),
    SessionPhase.done => null,
  };

  List<Widget> _buildForm() => [
    AppTextField(
      label: 'Hasil Observasi',
      controller: _observation,
      placeholder:
          'Tulis temuan utama dan saran untuk orang tua dengan bahasa yang mudah dipahami.',
      multiline: true,
      maxLength: 3500,
      textCapitalization: TextCapitalization.sentences,
      onChanged: (_) => setState(() {}),
    ),
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        const SectionHeader('Rekomendasi'),
        const AppText('Pilih minimal satu.', variant: AppTextVariant.caption),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final title in recommendationTitles)
              AppChoiceChip(
                label: title,
                tag: true,
                selected: _recommendations.contains(title),
                onTap: () =>
                    setState(() => _recommendations.remove(title) || _recommendations.add(title)),
              ),
          ],
        ),
      ],
    ),
  ];

  List<Widget> _buildResult(ConsultSession session) => [
    const SectionHeader('Hasil Observasi', right: Pill('Terkirim', tone: Tone.green)),
    ClayCard(child: AppText(session.observation ?? 'Belum ada catatan.')),
    if (session.recommendations.isNotEmpty) ...[
      const SectionHeader('Rekomendasi'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final title in session.recommendations) Pill(title, tone: Tone.blue, large: true),
        ],
      ),
    ],
    SoftButton(
      title: 'Chat Orang Tua',
      icon: Feather.messageCircle,
      color: AppColors.primary,
      onTap: _busy ? null : () => _chat(session),
    ),
  ];
}

class _Hero extends ConsumerWidget {
  const _Hero(this.session);

  final ConsultSession session;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = switch (session.childId) {
      final id? => ref.watch(consultChildProvider(id)).value,
      null => null,
    };
    return ClayCard.tone(
      Tone.blue,
      child: Column(
        spacing: 10,
        children: [
          BearAvatar(gender: session.childGender, size: 96),
          AppText(
            [session.childName, if (detail?.age case final age?) '$age tahun'].join(', '),
            textAlign: TextAlign.center,
            style: AppFonts.heading(22, height: 30),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              Pill(
                'Orang tua: ${session.parent}',
                tone: Tone.blue,
                icon: Feather.user,
                background: Colors.white,
              ),
              for (final need in detail?.needs ?? const <String>[]) Pill(need, tone: Tone.yellow),
            ],
          ),
        ],
      ),
    );
  }
}
