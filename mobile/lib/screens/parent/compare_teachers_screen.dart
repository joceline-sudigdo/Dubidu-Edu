import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/child.dart';
import '../../models/skill.dart';
import '../../models/teacher.dart';
import '../../models/tone.dart';
import '../../services/matching.dart';
import '../../services/parent_home.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/avatar.dart';
import '../../widgets/chat_icon.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/compare.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import 'connect_teacher.dart';

/// Dua teacher berdampingan, dengan rekomendasi untuk anak yang dipilih.
class CompareTeachersScreen extends ConsumerStatefulWidget {
  const CompareTeachersScreen({super.key, required this.teacherIds, this.childId});

  final (String, String) teacherIds;
  final String? childId;

  @override
  ConsumerState<CompareTeachersScreen> createState() => _CompareTeachersScreenState();
}

class _CompareTeachersScreenState extends ConsumerState<CompareTeachersScreen> {
  bool _connecting = false;

  /// Dari pencarian kalau ada; saat halaman dibuka langsung, dari profil publiknya.
  AsyncValue<Teacher> _teacher(String id) {
    final known = ref.watch(matchingProvider.select((state) => state.teachers[id]));
    return known == null
        ? ref.watch(teacherProfileProvider(id)).whenData((profile) => profile.teacher)
        : AsyncData(known);
  }

  Future<void> _connect(Child child, Teacher teacher) async {
    setState(() => _connecting = true);
    await connectTeacher(context, ref, child, teacher);
    if (mounted) setState(() => _connecting = false);
  }

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Bandingkan Teacher');
    final (idA, idB) = widget.teacherIds;
    final homeState = ref.watch(parentHomeProvider);
    final stateA = _teacher(idA);
    final stateB = _teacher(idB);
    final home = homeState.value;
    final a = stateA.value;
    final b = stateB.value;
    if (home == null || a == null || b == null) {
      final states = [homeState, stateA, stateB];
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: states.where((s) => !s.isLoading && s.hasError).firstOrNull?.error,
            onRetry: () {
              if (homeState.hasError) ref.invalidate(parentHomeProvider);
              if (stateA.hasError) ref.invalidate(teacherProfileProvider(idA));
              if (stateB.hasError) ref.invalidate(teacherProfileProvider(idB));
            },
          ),
        ],
      );
    }
    final child =
        home.children.where((child) => child.id == widget.childId).firstOrNull ??
        home.children.firstOrNull;
    if (child == null) {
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

    final matching = ref.watch(matchingProvider);
    final matchA = matching.score(a, child);
    final matchB = matching.score(b, child);
    final best = matchA == matchB ? (a.rating >= b.rating ? a : b) : (matchA > matchB ? a : b);

    return AppScreen(
      header: header,
      children: [
        ComparePair(_head(a, matchA, compareColorA), _head(b, matchB, compareColorB), versus: true),
        CompareRecommendation(
          name: withoutTitle(best.name),
          reason:
              'lebih cocok untuk ${child.name} dengan kecocokan ${math.max(matchA, matchB)}%, '
              'terutama di ${joinSkills(child.needs)}.',
        ),
        const SectionHeader('Keunggulan Masing-masing'),
        ComparePair(_wins(a, b, compareColorA), _wins(b, a, compareColorB)),
        const SectionHeader('Kompetensi'),
        ClayCard(
          child: Column(
            spacing: 14,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: 20,
                children: [
                  Flexible(
                    child: _Legend(color: compareColorA, label: firstName(a.name)),
                  ),
                  Flexible(
                    child: _Legend(color: compareColorB, label: firstName(b.name)),
                  ),
                ],
              ),
              // kebutuhan anak paling atas
              for (final skill in {...child.needs, ...Skill.values})
                _SkillRow(
                  skill: skill,
                  a: a.skills[skill]!,
                  b: b.skills[skill]!,
                  needed: child.needs.contains(skill),
                ),
            ],
          ),
        ),
        const SectionHeader('Statistik'),
        ClayCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: Column(
            children: [
              CompareStat('Rating', a.rating, b.rating, (value) => value.toStringAsFixed(1)),
              CompareStat('Ulasan', a.reviews, b.reviews, (value) => '$value'),
              CompareStat('Pengalaman', a.experience, b.experience, (value) => '$value thn'),
              CompareStat('Sesi Selesai', a.sessions, b.sessions, (value) => '$value'),
              CompareStat('Respons', a.responseRate, b.responseRate, (value) => '$value%'),
              CompareStat(
                'Harga',
                a.price,
                b.price,
                (value) => formatRupiah(value.toInt()),
                lowerIsBetter: true,
                last: true,
              ),
            ],
          ),
        ),
        Row(
          spacing: 10,
          children: [
            for (final (teacher, color) in [(a, compareColorA), (b, AppColors.primaryDark)])
              Expanded(
                child: _ConnectButton(
                  teacher: teacher,
                  color: color,
                  connected: matching.isConnected(teacher, child),
                  onPressed: _connecting ? null : () => _connect(child, teacher),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _head(Teacher teacher, int match, Color color) => CompareHead(
    avatar: Avatar(name: teacher.name, url: teacher.avatarUrl, size: 64, ring: color),
    name: teacher.name,
    match: match,
    color: color,
  );

  Widget _wins(Teacher teacher, Teacher other, Color color) => CompareWins(
    title: '${firstName(teacher.name)} lebih jago di',
    empty: 'Kompetensi relatif setara',
    wins: [
      for (final skill in Skill.values)
        if (teacher.skills[skill]! - other.skills[skill]! >= 5) skill.label,
    ],
    color: color,
  );
}

class _ConnectButton extends StatelessWidget {
  const _ConnectButton({
    required this.teacher,
    required this.color,
    required this.connected,
    required this.onPressed,
  });

  final Teacher teacher;
  final Color color;
  final bool connected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => PrimaryButton(
    title: connected ? 'Buka Chat' : 'Connect ${firstName(teacher.name)}',
    leading: connected ? const ChatIcon() : null,
    icon: connected ? null : Feather.send,
    color: color,
    onPressed: onPressed,
  );
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        CircleAvatar(radius: 5, backgroundColor: color),
        Flexible(
          child: AppText(
            label,
            maxLines: 1,
            variant: AppTextVariant.caption,
            color: AppColors.text,
          ),
        ),
      ],
    );
  }
}

/// Dua batang yang tumbuh dari tengah: teacher pertama ke kiri, kedua ke kanan.
class _SkillRow extends StatelessWidget {
  const _SkillRow({required this.skill, required this.a, required this.b, required this.needed});

  final Skill skill;
  final int a;
  final int b;
  final bool needed;

  @override
  Widget build(BuildContext context) {
    Widget value(int value, Color color, {required bool best}) => SizedBox(
      width: 32,
      child: AppText(
        '$value',
        textAlign: TextAlign.center,
        style: best ? AppFonts.bodyBold(14, color: color) : AppFonts.body(14, color: color),
      ),
    );
    Widget bar(int value, Color color) => Expanded(
      child: LinearProgressIndicator(
        value: value / 100,
        minHeight: 10,
        color: color,
        backgroundColor: AppColors.inputBackground,
        borderRadius: BorderRadius.circular(5),
      ),
    );
    return MergeSemantics(
      child: Column(
        spacing: 6,
        children: [
          Row(
            children: [
              value(a, compareColorA, best: a >= b),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  spacing: 6,
                  children: [
                    Flexible(
                      child: AppText(skill.label, maxLines: 1, style: AppFonts.bodyBold(14)),
                    ),
                    if (needed) const Pill('Kebutuhan', tone: Tone.blue),
                  ],
                ),
              ),
              value(b, AppColors.yellowDark, best: b >= a),
            ],
          ),
          Row(
            spacing: 6,
            children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.rtl,
                  child: Row(children: [bar(a, compareColorA)]),
                ),
              ),
              bar(b, compareColorB),
            ],
          ),
        ],
      ),
    );
  }
}
