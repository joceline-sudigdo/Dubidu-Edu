import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/child.dart';
import '../../models/skill.dart';
import '../../models/teacher.dart';
import '../../services/api_errors.dart';
import '../../services/matching.dart';
import '../../services/parent_home.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/child_switcher.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/match_limit.dart';
import '../../widgets/matching.dart';
import 'connect_teacher.dart';
import 'teacher_match_card.dart';

/// Lima teacher paling cocok untuk anak yang dipilih.
class FindTeacherScreen extends ConsumerStatefulWidget {
  const FindTeacherScreen({super.key});

  @override
  ConsumerState<FindTeacherScreen> createState() => _FindTeacherScreenState();
}

class _FindTeacherScreenState extends ConsumerState<FindTeacherScreen> {
  String? _childId;
  List<String> _compare = const [];

  /// Jatah skip habis, tapi pengguna memilih melihat lagi daftar terakhir.
  bool _showLast = false;

  /// Teacher yang penawarannya sedang dikirim, dan yang kartunya sedang bergeser keluar.
  String? _connecting;
  final _leaving = <String>{};
  Object? _error;

  MatchingNotifier get _matching => ref.read(matchingProvider.notifier);

  @override
  void initState() {
    super.initState();
    unawaited(_loadFirst());
  }

  Future<void> _loadFirst() async {
    try {
      final home = await ref.read(parentHomeProvider.future);
      if (mounted && home.children.isNotEmpty) await _load(home.children.first);
    } on Exception {
      // halaman menampilkan kegagalan dari parentHomeProvider sendiri
    }
  }

  Future<void> _load(Child child) async {
    setState(() => _error = null);
    try {
      await _matching.load(child);
    } on Exception catch (error) {
      if (!mounted) return;
      if (ref.read(matchingProvider).shown.containsKey(child.id)) {
        await showAlert(context, 'Daftar teacher belum termuat', errorMessage(error));
      } else {
        setState(() => _error = error);
      }
    }
  }

  void _changeChild(Child child) {
    setState(() {
      _childId = child.id;
      _compare = const [];
    });
    unawaited(_load(child));
  }

  void _toggleCompare(String id) => setState(() {
    if (_compare.contains(id)) {
      _compare = [..._compare]..remove(id);
    } else {
      // paling banyak dua; yang paling lama dipilih diganti
      _compare = [if (_compare.isNotEmpty) _compare.last, id];
    }
  });

  Future<void> _skip(Child child, Teacher teacher) async {
    if (!_leaving.add(teacher.id)) return;
    setState(() => _compare = [..._compare]..remove(teacher.id));
    await Future<void>.delayed(matchLeaveDuration);
    if (!mounted) return;
    try {
      final skipped = _matching.skip(child, teacher);
      setState(() => _leaving.remove(teacher.id));
      await skipped;
    } on Exception catch (error) {
      if (mounted) await showAlert(context, 'Belum bisa melewati teacher', errorMessage(error));
    }
  }

  Future<void> _connect(Child child, Teacher teacher) async {
    if (_connecting != null) return;
    if (!ref.read(matchingProvider).isConnected(teacher, child)) {
      final yes = await showConfirm(
        context,
        'Kirim penawaran?',
        'Kami akan mengirim pesan penawaran ke ${teacher.name} untuk ${child.name}.',
        confirm: 'Kirim',
      );
      if (!yes || !mounted) return;
    }
    setState(() => _connecting = teacher.id);
    // tombol berhenti berputar begitu penawaran selesai, bukan setelah chat ditutup
    final sub = ref.listenManual(matchingProvider.select((state) => state.connected), (_, _) {
      if (mounted) setState(() => _connecting = null);
    });
    await connectTeacher(context, ref, child, teacher);
    sub.close();
    if (mounted) setState(() => _connecting = null);
  }

  void _resetDemo(Child child) {
    setState(() {
      _showLast = false;
      _compare = const [];
    });
    unawaited(_matching.resetDemo(child).catchError((_) {}));
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Teacher Matching');
    final async = ref.watch(parentHomeProvider);
    final home = async.value;
    if (home == null) {
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: async.isLoading ? null : async.error,
            onRetry: () {
              ref.invalidate(parentHomeProvider);
              unawaited(_loadFirst());
            },
          ),
        ],
      );
    }
    if (home.children.isEmpty) {
      return const AppScreen(
        header: header,
        children: [
          EmptyState(
            title: 'Belum ada data anak',
            subtitle: 'Lengkapi profil anak dulu untuk mencari shadow teacher.',
          ),
        ],
      );
    }

    final child =
        home.children.where((child) => child.id == _childId).firstOrNull ?? home.children.first;
    final matching = ref.watch(matchingProvider);
    // Dubidu Plus: tanpa batas
    final skipsLeft = home.plus ? null : matching.skipsLeft;
    final resetDemo = _matching.isDemo ? () => _resetDemo(child) : null;

    if (skipsLeft == 0 && !_showLast) {
      return AppScreen(
        header: header,
        children: [
          MatchLimit(
            noun: 'teacher',
            onShowLast: () => setState(() => _showLast = true),
            onResetDemo: resetDemo,
          ),
        ],
      );
    }

    final teachers = matching.shown[child.id];
    return AppScreen(
      header: header,
      footer: _compare.isEmpty
          ? null
          : CompareBar(
              count: _compare.length,
              noun: 'teacher',
              onCompare: () => context.push(
                '/bandingkan-teacher?a=${_compare[0]}&b=${_compare[1]}&child=${child.id}',
              ),
            ),
      children: [
        ChildSwitcher(value: child, children: home.children, onChanged: _changeChild),
        MatchIntro(
          title: '$matchCount teacher paling cocok untuk ${child.name}',
          text:
              'Dipilih berdasarkan kebutuhan ${joinSkills(child.needs)}, rating, dan lokasi '
              '(${child.city}).',
          skipsLeft: skipsLeft,
          onResetDemo: resetDemo,
        ),
        if (teachers == null)
          LoadState(error: _error, onRetry: () => _load(child))
        else if (teachers.isEmpty)
          const EmptyState(
            title: 'Belum ada teacher yang cocok',
            subtitle: 'Teacher baru terus bergabung. Coba lagi nanti, ya.',
          )
        else
          for (final teacher in teachers)
            MatchCardMotion(
              key: ValueKey(teacher.id),
              leaving: _leaving.contains(teacher.id),
              child: TeacherMatchCard(
                teacher: teacher,
                match: matching.score(teacher, child),
                comparing: _compare.contains(teacher.id),
                connected: matching.isConnected(teacher, child),
                connecting: _connecting == teacher.id,
                onToggleCompare: () => _toggleCompare(teacher.id),
                onOpenProfile: () =>
                    context.push('/profil-teacher/${teacher.id}?child=${child.id}'),
                onSkip: skipsLeft == 0 ? null : () => _skip(child, teacher),
                onConnect: () => _connect(child, teacher),
              ),
            ),
      ],
    );
  }
}
