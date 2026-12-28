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
import '../../widgets/empty_state.dart';
import '../../widgets/pill.dart';
import '../../widgets/primary_button.dart';
import 'connect_teacher.dart';

const _colorA = AppColors.primary;
const _colorB = AppColors.yellow;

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

    List<Skill> wins(Teacher winner, Teacher other) => [
      for (final skill in Skill.values)
        if (winner.skills[skill]! - other.skills[skill]! >= 5) skill,
    ];

    return AppScreen(
      header: header,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Expanded(
                child: _Head(teacher: a, match: matchA, color: _colorA),
              ),
              Center(
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.primaryDark,
                  child: AppText('VS', style: AppFonts.heading(13, color: Colors.white)),
                ),
              ),
              Expanded(
                child: _Head(teacher: b, match: matchB, color: _colorB),
              ),
            ],
          ),
        ),
        _Recommendation(teacher: best, child: child, match: math.max(matchA, matchB)),
        const SectionHeader('Keunggulan Masing-masing'),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Expanded(
                child: _Wins(teacher: a, wins: wins(a, b), color: _colorA),
              ),
              Expanded(
                child: _Wins(teacher: b, wins: wins(b, a), color: _colorB),
              ),
            ],
          ),
        ),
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
                    child: _Legend(color: _colorA, label: firstName(a.name)),
                  ),
                  Flexible(
                    child: _Legend(color: _colorB, label: firstName(b.name)),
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
              _StatRow('Rating', a.rating, b.rating, (value) => value.toStringAsFixed(1)),
              _StatRow('Ulasan', a.reviews, b.reviews, (value) => '$value'),
              _StatRow('Pengalaman', a.experience, b.experience, (value) => '$value thn'),
              _StatRow('Sesi Selesai', a.sessions, b.sessions, (value) => '$value'),
              _StatRow('Respons', a.responseRate, b.responseRate, (value) => '$value%'),
              _StatRow(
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
            for (final (teacher, color) in [(a, _colorA), (b, AppColors.primaryDark)])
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

class _Head extends StatelessWidget {
  const _Head({required this.teacher, required this.match, required this.color});

  final Teacher teacher;
  final int match;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 18),
      edge: color,
      edgeWidth: const EdgeInsets.fromLTRB(2, 2, 2, 4),
      child: Column(
        spacing: 8,
        children: [
          Avatar(name: teacher.name, url: teacher.avatarUrl, size: 64, ring: color),
          AppText(
            teacher.name,
            maxLines: 2,
            textAlign: TextAlign.center,
            style: AppFonts.headingSemiBold(14, height: 19),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: AppText(
              '$match% Match',
              style: AppFonts.bodyBold(
                13,
                // putih di atas kuning tidak terbaca
                color: color == _colorB ? AppColors.text : Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Recommendation extends StatelessWidget {
  const _Recommendation({required this.teacher, required this.child, required this.match});

  final Teacher teacher;
  final Child child;
  final int match;

  @override
  Widget build(BuildContext context) {
    return ClayCard.tone(
      Tone.green,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            spacing: 6,
            children: [
              const Icon(Mci.starFourPoints, size: 20, color: AppColors.green),
              Expanded(
                child: AppText(
                  'Rekomendasi Dubidu',
                  style: AppFonts.headingSemiBold(16, color: AppColors.green),
                ),
              ),
            ],
          ),
          Text.rich(
            TextSpan(
              text: withoutTitle(teacher.name),
              style: AppFonts.bodyBold(15, height: 22),
              children: [
                TextSpan(
                  text:
                      ' lebih cocok untuk ${child.name} dengan kecocokan $match%, terutama di '
                      '${joinSkills(child.needs)}.',
                  style: AppFonts.body(15, height: 22),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Wins extends StatelessWidget {
  const _Wins({required this.teacher, required this.wins, required this.color});

  final Teacher teacher;
  final List<Skill> wins;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      padding: const EdgeInsets.all(14),
      edge: color,
      edgeWidth: const EdgeInsets.fromLTRB(1, 4, 1, 3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          AppText('${firstName(teacher.name)} lebih jago di', style: AppFonts.bodyBold(14)),
          if (wins.isEmpty)
            const AppText('Kompetensi relatif setara', variant: AppTextVariant.caption),
          for (final skill in wins)
            Row(
              spacing: 6,
              children: [
                const Icon(Feather.checkCircle, size: 14, color: AppColors.green),
                Expanded(
                  child: AppText(
                    skill.label,
                    variant: AppTextVariant.caption,
                    color: AppColors.text,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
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
              value(a, _colorA, best: a >= b),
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
                  child: Row(children: [bar(a, _colorA)]),
                ),
              ),
              bar(b, _colorB),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(
    this.label,
    this.a,
    this.b,
    this.format, {
    this.lowerIsBetter = false,
    this.last = false,
  });

  final String label;

  /// `null` = tidak diketahui.
  final num? a;
  final num? b;
  final String Function(num value) format;
  final bool lowerIsBetter;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final a = this.a;
    final b = this.b;
    final order = a == null || b == null ? 0 : a.compareTo(b) * (lowerIsBetter ? -1 : 1);

    Widget side(num? value, {required bool best, required bool left}) {
      final parts = [
        if (best) const Icon(Feather.check, size: 14, color: AppColors.green),
        Flexible(
          child: AppText(
            value == null ? '-' : format(value),
            maxLines: 1,
            style: best ? AppFonts.bodyBold(15) : AppFonts.body(15),
          ),
        ),
      ];
      return Expanded(
        child: Row(
          mainAxisAlignment: left ? MainAxisAlignment.end : MainAxisAlignment.start,
          spacing: 4,
          children: left ? parts : parts.reversed.toList(),
        ),
      );
    }

    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: last ? null : const Border(bottom: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            side(a, best: order > 0, left: true),
            SizedBox(
              width: 100,
              child: AppText(label, variant: AppTextVariant.caption, textAlign: TextAlign.center),
            ),
            side(b, best: order < 0, left: false),
          ],
        ),
      ),
    );
  }
}
