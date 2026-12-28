import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/rewards.dart';
import '../../models/tone.dart';
import '../../services/api_errors.dart';
import '../../services/fish_log.dart';
import '../../services/rewards.dart';
import '../../services/session.dart';
import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../utils/app_link.dart';
import '../../utils/format.dart';
import '../../widgets/app_screen.dart';
import '../../widgets/app_text.dart';
import '../../widgets/clay_card.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/edge_scroll.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/fish_celebration.dart';
import '../../widgets/icon_button.dart';
import '../../widgets/on_visible.dart';
import '../../widgets/pill.dart';
import '../../widgets/tappable.dart';
import 'reward_style.dart';
import 'voucher_list.dart';

const _all = 'Semua';

/// Yang terjadi saat tombol misi ditekan.
enum _MissionKind { claim, open, share }

typedef _MissionStyle = ({IconData icon, Tone tone, _MissionKind kind, String? path});

/// Misi yang belum dikenal aplikasi langsung bisa diklaim.
_MissionStyle _missionStyle(Mission mission) {
  _MissionStyle open(IconData icon, Tone tone, String path) =>
      (icon: icon, tone: tone, kind: _MissionKind.open, path: path);
  return switch (mission.id) {
    'm-review' => open(Feather.edit3, Tone.blue, '/beri-ulasan'),
    'm-webinar' => open(Feather.users, Tone.yellow, '/komunitas'),
    't-review' => open(Feather.messageSquare, Tone.blue, '/teacher/ulasan'),
    't-match' => open(Feather.heart, Tone.red, '/teacher/cari-anak'),
    'm-invite' ||
    't-invite' => (icon: Feather.userPlus, tone: Tone.yellow, kind: _MissionKind.share, path: null),
    _ => (icon: Feather.checkCircle, tone: Tone.green, kind: _MissionKind.claim, path: null),
  };
}

/// Doobie Rewards: level, misi harian, voucher, dan penukaran ikan dengan hadiah.
class RewardsScreen extends ConsumerStatefulWidget {
  const RewardsScreen({super.key});

  @override
  ConsumerState<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends ConsumerState<RewardsScreen> {
  final _historyKey = GlobalKey();
  String _category = _all;
  bool _showHistory = false;

  /// Misi atau hadiah yang sedang dikirim ke server.
  String? _busyId;

  Future<void> _run(String id, String failure, Future<void> Function() action) async {
    if (_busyId != null) return;
    setState(() => _busyId = id);
    try {
      await action();
    } catch (error) {
      if (mounted) await showAlert(context, failure, errorMessage(error));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _doMission(Mission mission) async {
    final (:kind, :path, icon: _, tone: _) = _missionStyle(mission);
    switch (kind) {
      case _MissionKind.claim:
        await _run(mission.id, 'Misi belum bisa diklaim', () async {
          final reward = await ref.read(rewardsProvider.notifier).claim(mission);
          if (mounted) await showFishCelebration(context, reward, 'Misi selesai!');
        });
      case _MissionKind.open when path == '/komunitas':
        context.go(
          ref.read(sessionProvider)?.role == UserRole.teacher ? '/teacher/komunitas' : path!,
        );
      case _MissionKind.open:
        await context.push(path!);
      case _MissionKind.share:
        final teacher = ref.read(sessionProvider)?.role == UserRole.teacher;
        await SharePlus.instance.share(
          ShareParams(
            text:
                '${teacher ? 'Gabung jadi shadow teacher di Dubidu!' : 'Yuk gabung Dubidu!'} 🐟\n'
                '${appLink('/')}',
          ),
        );
    }
  }

  Future<void> _redeem(RewardsBoard board, Reward reward) async {
    if (board.isLocked(reward)) {
      return showAlert(
        context,
        'Belum terbuka',
        'Hadiah ini terbuka di Lv ${reward.minLevel}. Kumpulkan ikan lagi ya!',
      );
    }
    if (board.points < reward.cost) {
      return showAlert(
        context,
        'Ikan belum cukup',
        'Kamu butuh ${formatNumber(reward.cost - board.points)} ikan lagi untuk menukar hadiah '
            'ini.',
      );
    }
    final confirmed = await showConfirm(
      context,
      'Tukar ${reward.title}?',
      '${formatNumber(reward.cost)} ikan akan dipakai untuk hadiah ini.',
      confirm: 'Tukar',
    );
    if (!confirmed || !mounted) return;
    await _run(reward.id, 'Penukaran gagal', () async {
      final code = await ref.read(rewardsProvider.notifier).redeem(reward);
      if (!mounted) return;
      await showAlert(
        context,
        'Penukaran berhasil',
        'Kode voucher kamu: $code. Vouchernya juga tersimpan di bagian Voucher Saya.',
        kind: AlertKind.success,
      );
    });
  }

  void _toggleHistory() {
    setState(() => _showHistory = !_showHistory);
    if (!_showHistory) return;
    // ikut digulir supaya isinya langsung kelihatan
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_historyKey.currentContext case final target?) {
        Scrollable.ensureVisible(target, duration: const Duration(milliseconds: 300));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final role = ref.watch(sessionProvider)?.role;
    if (role == UserRole.psychologist) {
      return const AppScreen(
        header: ScreenHeader(title: 'Doobie Rewards'),
        children: [EmptyState(title: 'Khusus orang tua & teacher')],
      );
    }

    final async = ref.watch(rewardsProvider);
    final board = async.value;
    void refresh() => ref.invalidate(rewardsProvider);
    return OnVisible(
      onVisible: refresh,
      child: AppScreen(
        header: ScreenHeader(
          title: 'Doobie Rewards',
          right: CircleIconButton(
            icon: Feather.helpCircle,
            label: 'Cara dapat ikan',
            color: AppColors.primary,
            onTap: () => showAlert(
              context,
              'Cara dapat ikan',
              'Check-in setiap hari dan selesaikan misi. Ikan bisa ditukar dengan hadiah dan '
                  'menaikkan level kamu.',
            ),
          ),
        ),
        children: board == null
            ? [LoadState(error: async.isLoading ? null : async.error, onRetry: refresh)]
            : _content(board, teacher: role == UserRole.teacher),
      ),
    );
  }

  List<Widget> _content(RewardsBoard board, {required bool teacher}) {
    final levelTitle = teacher ? 'Pendamping' : 'Keluarga';
    final vouchers = [
      for (final voucher in board.vouchers)
        if (voucher.usable) voucher,
    ];
    final categories = {_all, for (final reward in board.rewards) reward.category};
    final category = categories.contains(_category) ? _category : _all;
    final shown = [
      for (final reward in board.rewards)
        if (category == _all || reward.category == category) reward,
    ];
    return [
      _Balance(board, levelTitle: levelTitle),
      _LevelPath(board, title: levelTitle),
      ClayCard(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 6,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: _CardTitle('Misi Hari Ini', 'Kumpulkan ikan lebih cepat'),
            ),
            for (final mission in board.missions)
              _MissionRow(
                mission,
                claimed: board.claimed.contains(mission.id),
                busy: _busyId == mission.id,
                onTap: () => _doMission(mission),
              ),
          ],
        ),
      ),
      const SectionHeader('Voucher Saya'),
      VoucherList(vouchers: vouchers, rewards: board.rewards),
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader('Tukar Hadiah'),
          AppText(
            'Hadiah manis untuk ${teacher ? 'pendamping hebat' : 'bunda dan si kecil'}',
            variant: AppTextVariant.caption,
          ),
        ],
      ),
      EdgeScroll(
        spacing: 8,
        children: [
          for (final name in categories)
            Pill(
              name,
              tone: Tone.blue,
              large: true,
              solid: name == category,
              background: name == category ? null : Colors.white,
              onTap: () => setState(() => _category = name),
            ),
        ],
      ),
      for (var i = 0; i < shown.length; i += 2)
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              for (final reward in [shown[i], shown.elementAtOrNull(i + 1)])
                Expanded(
                  child: reward == null
                      ? const SizedBox.shrink()
                      : _RewardCard(
                          reward,
                          locked: board.isLocked(reward),
                          redeemed: vouchers.any((voucher) => voucher.rewardId == reward.id),
                          busy: _busyId == reward.id,
                          onRedeem: () => _redeem(board, reward),
                        ),
                ),
            ],
          ),
        ),
      Center(
        child: Tappable(
          expanded: _showHistory,
          onTap: _toggleHistory,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              spacing: 2,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    const AppText('Riwayat Ikan', variant: AppTextVariant.link),
                    Icon(
                      _showHistory ? Feather.chevronUp : Feather.arrowRight,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ],
                ),
                const AppText('Lihat perolehan & penukaran', variant: AppTextVariant.caption),
              ],
            ),
          ),
        ),
      ),
      if (_showHistory) _History(key: _historyKey, vouchers: board.vouchers),
    ];
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.title, this.subtitle);

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Semantics(header: true, child: AppText(title, style: AppFonts.heading(17, height: 24))),
      AppText(subtitle, variant: AppTextVariant.caption),
    ],
  );
}

/// Saldo ikan dan perjalanan ke level berikutnya.
class _Balance extends StatelessWidget {
  const _Balance(this.board, {required this.levelTitle});

  final RewardsBoard board;
  final String levelTitle;

  @override
  Widget build(BuildContext context) {
    final RewardsBoard(:points, :collected, :level, :nextLevel, :goal) = board;
    final small = AppFonts.body(13, height: 18, color: Colors.white);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.primary, AppColors.primaryDark],
        ),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        boxShadow: AppShadow.button,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0x2EFFFFFF),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          const CircleAvatar(radius: 4, backgroundColor: AppColors.yellow),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: AppText(
                                'Lv ${level.number} · $levelTitle ${level.name}',
                                style: AppFonts.bodyBold(12, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppText('Ikan kamu', style: small),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        spacing: 6,
                        children: [
                          const Image(image: fishImage, width: 42, height: 28),
                          AppText(
                            formatNumber(points),
                            style: AppFonts.heading(36, height: 46, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Image.asset('assets/images/mascot/bear-fish.png', width: 110, height: 110),
            ],
          ),
          const Divider(height: 1, color: Color(0x33FFFFFF)),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 8,
            children: [
              AppText(
                [
                  formatNumber(collected),
                  if (nextLevel != null) '/ ${formatNumber(nextLevel.min)}',
                  'ikan terkumpul',
                ].join(' '),
                style: small,
              ),
              if (nextLevel != null)
                AppText(
                  'Menuju Lv ${nextLevel.number}',
                  style: AppFonts.bodyBold(13, height: 18, color: AppColors.yellow),
                ),
            ],
          ),
          ExcludeSemantics(
            child: LinearProgressIndicator(
              value: board.progress,
              minHeight: 10,
              borderRadius: BorderRadius.circular(5),
              color: AppColors.yellow,
              backgroundColor: const Color(0x40FFFFFF),
            ),
          ),
          if (goal != null)
            Row(
              spacing: 6,
              children: [
                const Icon(Feather.gift, size: 14, color: Colors.white),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (points < goal.cost) ...[
                          TextSpan(
                            text: '${formatNumber(goal.cost - points)} ikan lagi',
                            style: AppFonts.bodyBold(13, height: 18, color: Colors.white),
                          ),
                          TextSpan(text: ' untuk ${goal.title}'),
                        ] else if (board.isLocked(goal))
                          TextSpan(text: '${goal.title} terbuka di Lv ${goal.minLevel}')
                        else
                          TextSpan(text: 'Kamu bisa menukar ${goal.title}!'),
                      ],
                    ),
                    style: small,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// Jalur level: garis di belakang, lingkaran tiap level di atasnya.
class _LevelPath extends StatelessWidget {
  const _LevelPath(this.board, {required this.title});

  static const _bubbleHeight = 24.0;
  static const _circleHeight = 50.0;
  static const _line = 3.0;

  final RewardsBoard board;
  final String title;

  @override
  Widget build(BuildContext context) {
    final levels = board.levels;
    final steps = levels.length - 1;
    return ClayCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          _CardTitle('Jalur Level $title', 'Kenaikan tingkat membuka reward eksklusif'),
          Stack(
            children: [
              if (steps > 0)
                Positioned(
                  top: _bubbleHeight + (_circleHeight - _line) / 2,
                  left: 0,
                  right: 0,
                  // dari tengah lingkaran pertama sampai tengah lingkaran terakhir
                  child: FractionallySizedBox(
                    widthFactor: steps / levels.length,
                    child: LinearProgressIndicator(
                      value: board.nextLevel == null
                          ? 1
                          : (board.levelIndex + board.progress) / steps,
                      minHeight: _line,
                      borderRadius: BorderRadius.circular(2),
                      color: AppColors.primary,
                      backgroundColor: AppColors.border,
                    ),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (i, level) in levels.indexed)
                    Expanded(child: _step(level, i - board.levelIndex)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// [distance] = 0 untuk level sekarang, negatif untuk yang sudah dilewati.
  Widget _step(RewardLevel level, int distance) {
    final current = distance == 0;
    final reached = distance <= 0;
    Widget label(String text) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: AppText(
          text,
          style: current
              ? AppFonts.bodyBold(12, height: 17)
              : AppFonts.body(12, height: 17, color: AppColors.textSecondary),
        ),
      ),
    );
    return MergeSemantics(
      child: Column(
        children: [
          SizedBox(
            height: _bubbleHeight,
            // lebih lebar dari kolomnya
            child: !current
                ? null
                : OverflowBox(
                    maxWidth: 84,
                    alignment: Alignment.topCenter,
                    child: Container(
                      width: 84,
                      height: 19,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primaryDark,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: FittedBox(
                        child: AppText(
                          'Kamu di sini!',
                          style: AppFonts.bodyBold(10, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
          ),
          SizedBox(
            height: _circleHeight,
            child: Center(
              child: Container(
                width: current ? 50 : 40,
                height: current ? 50 : 40,
                decoration: BoxDecoration(
                  color: current
                      ? AppColors.yellow
                      : reached
                      ? AppColors.primary
                      : AppColors.inputBackground,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                ),
                child: current
                    ? const Center(child: Image(image: fishImage, width: 30, height: 20))
                    : Icon(
                        reached ? Feather.check : Feather.lock,
                        size: 16,
                        color: reached ? Colors.white : AppColors.textMuted,
                        semanticLabel: reached ? 'Tercapai' : 'Terkunci',
                      ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          label('Lv ${level.number}'),
          label(level.name),
          if (level.perk case final perk?)
            Container(
              margin: const EdgeInsets.fromLTRB(1, 4, 1, 0),
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
              decoration: BoxDecoration(
                color: reached ? AppColors.greenSoft : AppColors.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AppText(
                  perk.replaceAll(' ', '\n'), // satu kata per baris, kolomnya sempit
                  textAlign: TextAlign.center,
                  style: AppFonts.bodyBold(
                    10,
                    height: 13,
                    color: reached ? AppColors.green : AppColors.primary,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _MissionRow extends StatelessWidget {
  const _MissionRow(this.mission, {required this.claimed, required this.busy, required this.onTap});

  final Mission mission;
  final bool claimed;
  final bool busy;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (:icon, :tone, :kind, path: _) = _missionStyle(mission);
    final (background, foreground) = switch (kind) {
      _ when claimed => (AppColors.inputBackground, AppColors.textSecondary),
      _MissionKind.claim => (AppColors.green, Colors.white),
      _MissionKind.open => (AppColors.primary, Colors.white),
      _MissionKind.share => (AppColors.yellow, AppColors.text),
    };
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: kind == _MissionKind.claim && !claimed ? AppColors.primarySoft : null,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        spacing: 10,
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: tone.background,
            child: Icon(claimed ? Feather.check : icon, size: 18, color: tone.foreground),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(mission.title, style: AppFonts.bodyBold(14, height: 19)),
                AppText(mission.subtitle, variant: AppTextVariant.caption),
                _FishAmount('+${mission.reward}'),
              ],
            ),
          ),
          _SmallButton(
            claimed ? 'Selesai' : mission.actionLabel,
            label: claimed ? null : '${mission.actionLabel}: ${mission.title}',
            background: background,
            foreground: foreground,
            onTap: claimed || busy ? null : onTap,
          ),
        ],
      ),
    );
  }
}

class _RewardCard extends StatelessWidget {
  const _RewardCard(
    this.reward, {
    required this.locked,
    required this.redeemed,
    required this.busy,
    required this.onRedeem,
  });

  final Reward reward;
  final bool locked;

  /// Punya voucher hadiah ini yang masih berlaku.
  final bool redeemed;
  final bool busy;
  final VoidCallback onRedeem;

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = rewardStyle(reward.icon);
    final muted = locked || redeemed;
    return Opacity(
      opacity: locked ? 0.7 : 1,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadow.soft,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 90,
              decoration: BoxDecoration(
                color: tone.background,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(icon, size: 30, color: tone.foreground),
                  if (locked)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Pill(
                        'Lv ${reward.minLevel}',
                        icon: Feather.lock,
                        background: Colors.white,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            AppText(reward.title, style: AppFonts.bodyBold(14, height: 19)),
            AppText(reward.subtitle, variant: AppTextVariant.caption),
            const Spacer(),
            const SizedBox(height: 8),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: [
                _FishAmount(formatNumber(reward.cost)),
                _SmallButton(
                  locked
                      ? 'Terkunci'
                      : redeemed
                      ? 'Tukar lagi'
                      : 'Tukar',
                  label: 'Tukar ${reward.title}',
                  background: muted ? AppColors.inputBackground : AppColors.primary,
                  foreground: muted ? AppColors.textSecondary : Colors.white,
                  onTap: busy ? null : onRedeem,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _FishAmount extends StatelessWidget {
  const _FishAmount(this.amount);

  final String amount;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$amount ikan',
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 5,
      children: [
        const Image(image: fishImage, width: 18, height: 12),
        AppText(amount, style: AppFonts.bodyBold(13, height: 18, color: AppColors.yellowDark)),
      ],
    ),
  );
}

class _SmallButton extends StatelessWidget {
  const _SmallButton(
    this.text, {
    required this.label,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String text;

  /// Dibacakan pembaca layar, lebih lengkap dari [text].
  final String? label;
  final Color background;
  final Color foreground;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    label: label,
    onTap: onTap,
    borderRadius: BorderRadius.circular(AppRadius.pill),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: AppText(text, style: AppFonts.bodyBold(12, color: foreground)),
    ),
  );
}

/// Ikan yang didapat sejak aplikasi dibuka, lalu semua penukaran.
class _History extends ConsumerWidget {
  const _History({super.key, required this.vouchers});

  final List<Voucher> vouchers;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = [
      for (final (:title, :amount, :at) in ref.watch(fishLogProvider))
        (title: title, time: '${relativeDay(at)}, ${formatTime(at)}', amount: amount),
      for (final voucher in vouchers)
        (title: 'Tukar ${voucher.title}', time: voucher.redeemedOn, amount: -voucher.cost),
    ];
    return ClayCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
      child: Column(
        children: [
          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: AppText(
                'Belum ada riwayat. Check-in atau selesaikan misi untuk mendapat ikan.',
                variant: AppTextVariant.caption,
              ),
            ),
          for (final (i, (:title, :time, :amount)) in rows.indexed) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(title, style: AppFonts.bodyBold(14, height: 20)),
                        AppText(time, variant: AppTextVariant.caption),
                      ],
                    ),
                  ),
                  AppText(
                    '${amount > 0 ? '+' : '-'}${formatNumber(amount.abs())}',
                    style: AppFonts.bodyBold(
                      15,
                      color: amount > 0 ? AppColors.green : AppColors.red,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
