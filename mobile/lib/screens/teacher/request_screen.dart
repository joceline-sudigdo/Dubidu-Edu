import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/engagement.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/child_matching.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import 'child_screen.dart';

/// Permintaan pendampingan dari orang tua: diterima atau dilewati.
class RequestScreen extends ConsumerStatefulWidget {
  const RequestScreen({super.key, required this.id});

  final String id;

  @override
  ConsumerState<RequestScreen> createState() => _RequestScreenState();
}

class _RequestScreenState extends ConsumerState<RequestScreen> {
  bool _sending = false;

  Future<void> _decline(Application request) async {
    final yes = await showConfirm(
      context,
      'Lewati permintaan ini?',
      'Orang tuanya akan diberi tahu bahwa kamu belum bisa mendampingi.',
      confirm: 'Lewati',
      destructive: true,
    );
    if (!yes || !mounted) return;
    setState(() => _sending = true);
    try {
      await ref.read(childMatchingProvider.notifier).decline(request);
    } on Exception catch (error) {
      await _failed('Permintaan belum dilewati', error);
      return;
    }
    if (mounted) _close();
  }

  Future<void> _accept(Application request) async {
    setState(() => _sending = true);
    final String? chatId;
    try {
      chatId = await ref.read(childMatchingProvider.notifier).accept(request);
    } on Exception catch (error) {
      await _failed('Tawaran belum diterima', error);
      return;
    }
    if (!mounted) return;
    if (chatId == null) {
      _close();
    } else {
      context.pushReplacement('/chat/$chatId');
    }
  }

  Future<void> _failed(String title, Exception error) async {
    if (!mounted) return;
    setState(() => _sending = false);
    // misalnya sudah dijawab dari HP lain
    ref.invalidate(childRequestProvider(widget.id));
    await showAlert(context, title, errorMessage(error));
  }

  void _close() => context.canPop() ? context.pop() : context.go('/teacher/riwayat');

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Permintaan Match');
    final async = ref.watch(childRequestProvider(widget.id));
    final data = async.value;
    if (data == null) {
      return AppScreen(
        header: header,
        children: [
          switch (async.error) {
            ApiException(status: 403 || 404) when !async.isLoading => const EmptyState(
              title: 'Permintaan tidak ditemukan',
            ),
            final error => LoadState(
              error: async.isLoading ? null : error,
              onRetry: () => ref.invalidate(childRequestProvider(widget.id)),
            ),
          },
        ],
      );
    }

    final (:application, :child) = data;
    final waiting = application.awaitsTeacher;
    return AppScreen(
      header: header,
      footer: waiting
          ? Row(
              spacing: 10,
              children: [
                Expanded(
                  flex: 2,
                  child: SoftButton(
                    title: 'Lewati',
                    icon: Feather.x,
                    height: 56,
                    onTap: _sending ? null : () => _decline(application),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: PrimaryButton(
                    title: _sending ? 'Mengirim...' : 'Terima Tawaran',
                    icon: Feather.check,
                    onPressed: _sending ? null : () => _accept(application),
                  ),
                ),
              ],
            )
          : null,
      children: [
        ChildHero(
          gender: child.gender,
          badge: const Pill('Siswa Baru', tone: Tone.blue, solid: true),
        ),
        Row(
          spacing: 10,
          children: [
            Expanded(child: AppText(child.title, style: AppFonts.heading(22, height: 30))),
            if (!waiting) Pill(application.status.label, tone: application.status.tone),
          ],
        ),
        ClayCard.tone(
          Tone.blue,
          child: Row(
            spacing: 10,
            children: [
              Icon(waiting ? Feather.lock : Feather.info, size: 18, color: AppColors.primary),
              Expanded(
                child: AppText(
                  waiting
                      ? 'Diajukan ${application.date}. Nama lengkap anak terlihat setelah kamu '
                            'menerima tawaran ini.'
                      : application.fromParent
                      ? 'Permintaan ini sudah diproses.'
                      : 'Pengajuan ini kamu kirim ke orang tuanya pada ${application.date}.',
                ),
              ),
            ],
          ),
        ),
        ChildDetails(child),
      ],
    );
  }
}
