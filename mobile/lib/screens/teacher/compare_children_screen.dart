import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/seeking_child.dart';
import '../../models/skill.dart';
import '../../services/child_matching.dart';
import '../../services/my_teacher.dart';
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
import '../../widgets/primary_button.dart';
import 'child_match_card.dart';
import 'connect_child.dart';

/// Dua anak berdampingan, dengan rekomendasi sesuai keahlian teacher.
class CompareChildrenScreen extends ConsumerStatefulWidget {
  const CompareChildrenScreen({super.key, required this.childIds});

  final (String, String) childIds;

  @override
  ConsumerState<CompareChildrenScreen> createState() => _CompareChildrenScreenState();
}

class _CompareChildrenScreenState extends ConsumerState<CompareChildrenScreen> {
  bool _connecting = false;

  Future<void> _connect(SeekingChild child) => connectChild(
    context,
    ref,
    child,
    onSending: (sending) {
      if (mounted) setState(() => _connecting = sending);
    },
  );

  @override
  Widget build(BuildContext context) {
    const header = ScreenHeader(title: 'Bandingkan Anak');
    final (idA, idB) = widget.childIds;
    final stateA = ref.watch(seekingChildProvider(idA));
    final stateB = ref.watch(seekingChildProvider(idB));
    final meState = ref.watch(myTeacherProvider);
    final me = meState.value;
    final states = [stateA, stateB, meState];
    if (me == null || !stateA.hasValue || !stateB.hasValue) {
      return AppScreen(
        header: header,
        children: [
          LoadState(
            error: states.where((s) => !s.isLoading && s.hasError).firstOrNull?.error,
            onRetry: () {
              if (stateA.hasError) ref.invalidate(seekingChildProvider(idA));
              if (stateB.hasError) ref.invalidate(seekingChildProvider(idB));
              if (meState.hasError) ref.invalidate(myTeacherProvider);
            },
          ),
        ],
      );
    }
    final a = stateA.value;
    final b = stateB.value;
    if (a == null || b == null) {
      return const AppScreen(
        header: header,
        children: [
          EmptyState(
            title: 'Profil tidak ditemukan',
            subtitle: 'Salah satu anak sudah tidak mencari pendamping.',
          ),
        ],
      );
    }

    final matchA = ref.watch(childMatchProvider(a)) ?? 0;
    final matchB = ref.watch(childMatchProvider(b)) ?? 0;
    final best = matchA >= matchB ? a : b;
    final connected = ref.watch(childMatchingProvider.select((state) => state.connected));
    final stats = _stats(a, b, matchA, matchB);

    return AppScreen(
      header: header,
      children: [
        ComparePair(_head(a, matchA, compareColorA), _head(b, matchB, compareColorB), versus: true),
        CompareRecommendation(
          name: best.initials,
          reason: [
            'paling sesuai dengan keahlianmu, dengan kecocokan ${math.max(matchA, matchB)}%',
            if (best.needs.isNotEmpty) ', terutama di ${joinSkills(best.needs)}',
            '.',
          ].join(),
        ),
        const SectionHeader('Keunggulan Masing-masing'),
        ComparePair(
          _wins(a, [
            for (final stat in stats)
              if (stat.better > 0) ?stat.win,
          ], compareColorA),
          _wins(b, [
            for (final stat in stats)
              if (stat.better < 0) ?stat.win,
          ], compareColorB),
        ),
        const SectionHeader('Kebutuhan vs Keahlianmu'),
        ComparePair(
          _NeedsCard(a, me.skills, compareColorA),
          _NeedsCard(b, me.skills, compareColorB),
        ),
        const AppText(
          'Angka menunjukkan skor keahlianmu di bidang kebutuhan anak.',
          variant: AppTextVariant.caption,
        ),
        const SectionHeader('Statistik'),
        ClayCard(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
          child: Column(
            children: [
              for (final (i, stat) in stats.indexed)
                CompareStat(
                  stat.label,
                  stat.a,
                  stat.b,
                  stat.format,
                  lowerIsBetter: stat.lowerIsBetter,
                  neutral: stat.win == null,
                  last: i == stats.length - 1,
                ),
            ],
          ),
        ),
        Row(
          spacing: 10,
          children: [
            for (final (child, color) in [(a, compareColorA), (b, AppColors.primaryDark)])
              Expanded(
                child: isChildConnected(connected, child)
                    ? PrimaryButton(
                        title: 'Buka Chat',
                        leading: const ChatIcon(),
                        color: color,
                        onPressed: _connecting ? null : () => _connect(child),
                      )
                    : PrimaryButton(
                        title: child.requestId == null
                            ? 'Ajukan ke ${child.initials}'
                            : connectLabel(child),
                        icon: child.requestId == null ? Feather.send : null,
                        color: color,
                        onPressed: _connecting ? null : () => _connect(child),
                      ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _head(SeekingChild child, int match, Color color) => CompareHead(
    avatar: BearAvatar(gender: child.gender, size: 64),
    name: child.initials,
    subtitle: [if (child.age case final age?) '$age tahun', ?child.city].join(' · '),
    match: match,
    color: color,
  );

  Widget _wins(SeekingChild child, List<String> wins, Color color) => CompareWins(
    title: '${child.initials} lebih unggul di',
    empty: 'Relatif setara',
    wins: wins,
    color: color,
  );

  /// Hanya yang diketahui untuk kedua anak.
  List<_Stat> _stats(SeekingChild a, SeekingChild b, int matchA, int matchB) {
    final requestA = a.request;
    final requestB = b.request;
    return [
      _Stat('Kecocokan', matchA, matchB, (value) => '$value%', win: 'Kecocokan lebih tinggi'),
      if ((a.distanceKm, b.distanceKm) case (final distanceA?, final distanceB?))
        _Stat(
          'Jarak',
          distanceA,
          distanceB,
          formatDistance,
          win: 'Lokasi lebih dekat',
          lowerIsBetter: true,
        ),
      if (requestA != null && requestB != null) ...[
        _Stat(
          'Budget/sesi',
          requestA.budget,
          requestB.budget,
          (value) => formatRupiah(value.toInt()),
          win: 'Budget lebih tinggi',
        ),
        _Stat(
          'Frekuensi',
          requestA.timesPerWeek,
          requestB.timesPerWeek,
          (value) => '${value}x/minggu',
        ),
        _Stat('Durasi sesi', requestA.minutes, requestB.minutes, (value) => '$value mnt'),
        _Stat(
          'Rating ortu',
          requestA.parentRating,
          requestB.parentRating,
          (value) => value.toStringAsFixed(1),
          win: 'Rating orang tua lebih tinggi',
        ),
      ],
    ];
  }
}

class _Stat {
  const _Stat(this.label, this.a, this.b, this.format, {this.win, this.lowerIsBetter = false});

  final String label;
  final num a;
  final num b;
  final String Function(num value) format;

  /// Keunggulan yang lebih baik; `null` = hanya informasi, tidak ada yang lebih baik.
  final String? win;
  final bool lowerIsBetter;

  /// Positif = anak pertama lebih baik, negatif = anak kedua.
  int get better => a.compareTo(b) * (lowerIsBetter ? -1 : 1);
}

class _NeedsCard extends StatelessWidget {
  const _NeedsCard(this.child, this.skills, this.color);

  final SeekingChild child;
  final Map<Skill, int> skills;
  final Color color;

  @override
  Widget build(BuildContext context) => ClayCard(
    padding: const EdgeInsets.all(14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        AppText(child.initials, style: AppFonts.bodyBold(14)),
        if (child.needs.isEmpty)
          AppText(
            child.tags.isEmpty ? 'Kebutuhan belum diisi' : child.tags.join(', '),
            variant: AppTextVariant.caption,
          ),
        for (final need in child.needs)
          MergeSemantics(
            child: Column(
              spacing: 4,
              children: [
                Row(
                  spacing: 4,
                  children: [
                    Expanded(child: AppText(need.label, style: AppFonts.body(13, height: 17))),
                    AppText('${skills[need]}', style: AppFonts.bodyBold(13)),
                  ],
                ),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: skills[need]! / 100,
                    minHeight: 8,
                    color: color,
                    backgroundColor: AppColors.inputBackground,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
