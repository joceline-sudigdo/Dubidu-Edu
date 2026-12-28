import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/seeking_child.dart';
import '../../services/api_errors.dart';
import '../../services/child_matching.dart';
import '../../services/matching.dart';
import '../../services/my_teacher.dart';
import '../../services/teacher_home.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/match_limit.dart';
import '../../widgets/matching.dart';
import 'child_match_card.dart';
import 'connect_child.dart';

/// Lima anak paling cocok dengan keahlian teacher.
class FindChildScreen extends ConsumerStatefulWidget {
  const FindChildScreen({super.key});

  @override
  ConsumerState<FindChildScreen> createState() => _FindChildScreenState();
}

class _FindChildScreenState extends ConsumerState<FindChildScreen> {
  List<String> _compare = const [];

  /// Jatah skip habis, tapi pengguna memilih melihat lagi daftar terakhir.
  bool _showLast = false;

  /// Anak yang pesannya sedang dikirim, dan yang kartunya sedang bergeser keluar.
  String? _connecting;
  final _leaving = <String>{};
  Object? _error;

  ChildMatchingNotifier get _matching => ref.read(childMatchingProvider.notifier);

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    if (_error != null) setState(() => _error = null);
    try {
      await _matching.load();
    } on Exception catch (error) {
      if (!mounted) return;
      if (ref.read(childMatchingProvider).shown != null) {
        await showAlert(context, 'Daftar anak belum termuat', errorMessage(error));
      } else {
        setState(() => _error = error);
      }
    }
  }

  void _toggleCompare(String id) => setState(() {
    if (_compare.contains(id)) {
      _compare = [..._compare]..remove(id);
    } else {
      // paling banyak dua; yang paling lama dipilih diganti
      _compare = [if (_compare.isNotEmpty) _compare.last, id];
    }
  });

  Future<void> _skip(SeekingChild child) async {
    if (!_leaving.add(child.id)) return;
    setState(() => _compare = [..._compare]..remove(child.id));
    await Future<void>.delayed(matchLeaveDuration);
    if (!mounted) return;
    try {
      final skipped = _matching.skip(child);
      setState(() => _leaving.remove(child.id));
      await skipped;
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Belum bisa melewati anak ini', errorMessage(error));
    }
  }

  Future<void> _connect(SeekingChild child) async {
    if (_connecting != null) return;
    await connectChild(
      context,
      ref,
      child,
      onSending: (sending) {
        if (mounted) setState(() => _connecting = sending ? child.id : null);
      },
    );
  }

  void _resetDemo() {
    setState(() {
      _showLast = false;
      _compare = const [];
    });
    unawaited(_matching.resetDemo().catchError((_) {}));
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Child Matching');
    final matching = ref.watch(childMatchingProvider);
    final plus = ref.watch(teacherHomeProvider).value?.plus ?? false;
    final me = ref.watch(myTeacherProvider).value;
    // Dubidu Plus: tanpa batas
    final skipsLeft = plus ? null : matching.skipsLeft;
    final resetDemo = _matching.isDemo ? _resetDemo : null;

    if (skipsLeft == 0 && !_showLast) {
      return AppScreen(
        header: header,
        children: [
          MatchLimit(
            noun: 'anak',
            onShowLast: () => setState(() => _showLast = true),
            onResetDemo: resetDemo,
          ),
        ],
      );
    }

    final children = matching.shown;
    if (children == null) {
      return AppScreen(
        header: header,
        children: [LoadState(error: _error, onRetry: _load)],
      );
    }
    final specialty = me?.headline.replaceFirst('Spesialis ', '');
    return AppScreen(
      header: header,
      footer: _compare.isEmpty
          ? null
          : CompareBar(
              count: _compare.length,
              noun: 'anak',
              onCompare: () =>
                  context.push('/teacher/bandingkan-anak?a=${_compare[0]}&b=${_compare[1]}'),
            ),
      children: [
        MatchIntro(
          title: '$matchCount anak paling cocok dengan keahlianmu',
          text: [
            if (me == null)
              'Dipilih berdasarkan spesialisasi dan lokasimu.'
            else
              'Dipilih berdasarkan spesialisasi kamu ($specialty) dan lokasi (${me.city}).',
            'Identitas anak ditampilkan dengan inisial.',
          ].join(' '),
          skipsLeft: skipsLeft,
          onResetDemo: resetDemo,
        ),
        if (children.isEmpty)
          const EmptyState(
            title: 'Belum ada anak yang cocok',
            subtitle: 'Keluarga baru terus bergabung. Coba lagi nanti, ya.',
          )
        else
          for (final child in children)
            MatchCardMotion(
              key: ValueKey(child.id),
              leaving: _leaving.contains(child.id),
              child: ChildMatchCard(
                child: child,
                match: ref.watch(childMatchProvider(child)) ?? 0,
                comparing: _compare.contains(child.id),
                connected: isChildConnected(matching.connected, child),
                connecting: _connecting == child.id,
                onToggleCompare: () => _toggleCompare(child.id),
                onOpenProfile: () => context.push('/teacher/anak/${child.id}'),
                onSkip: skipsLeft == 0 ? null : () => _skip(child),
                onConnect: () => _connect(child),
              ),
            ),
      ],
    );
  }
}
