import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_text.dart';
import 'back_button.dart';

/// Memberi tahu halaman bahwa tab yang sedang terbuka diketuk lagi → gulir ke atas.
class TabReselect extends InheritedNotifier<ValueNotifier<int>> {
  const TabReselect({super.key, required super.notifier, required super.child});
}

/// Kerangka halaman di dalam aplikasi: latar putih dengan puzzle samar yang melayang.
class AppScreen extends StatefulWidget {
  const AppScreen({
    super.key,
    required this.children,
    this.header,
    this.footer,
    this.title,
    this.pinned,
  });

  final Widget? header;

  /// Menempel di bawah layar, misalnya tombol utama.
  final Widget? footer;
  final List<Widget> children;

  /// Judul yang ikut tergulir, di atas [pinned].
  final Widget? title;

  /// Ikut tergulir sampai atas layar lalu menempel; isi di belakangnya tersamar.
  final Widget? pinned;

  @override
  State<AppScreen> createState() => _AppScreenState();
}

class _AppScreenState extends State<AppScreen> {
  final _scroll = ScrollController();
  int? _reselects;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reselects = context.dependOnInheritedWidgetOfExactType<TabReselect>()?.notifier?.value;
    final tapped = _reselects != null && _reselects != reselects;
    _reselects = reselects;
    // tab lain tetap hidup di belakang; hanya yang terlihat yang digulir
    if (tapped && _scroll.hasClients && TickerMode.valuesOf(context).enabled) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: _FloatingPuzzles()),
          SafeArea(
            child: Column(
              children: [
                if (widget.header != null)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: maxContentWidth),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                      child: widget.header,
                    ),
                  ),
                Expanded(child: widget.pinned == null ? _buildScroll() : _buildPinnedScroll()),
                if (widget.footer != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(top: BorderSide(color: AppColors.border)),
                    ),
                    child: Center(
                      heightFactor: 1,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: maxContentWidth - 40),
                        child: widget.footer,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScroll() => SingleChildScrollView(
    controller: _scroll,
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
    child: _content(widget.children),
  );

  Widget _buildPinnedScroll() => CustomScrollView(
    controller: _scroll,
    slivers: [
      if (widget.title case final title?)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          sliver: SliverToBoxAdapter(child: _content([title])),
        ),
      PinnedHeaderSliver(
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
              child: _content([widget.pinned!]),
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        sliver: SliverToBoxAdapter(child: _content(widget.children)),
      ),
    ],
  );

  Widget _content(List<Widget> children) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: maxContentWidth - 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: children,
      ),
    ),
  );
}

/// Judul selalu di tengah: sisi kiri (tombol kembali) dan kanan sama lebar.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.right, this.sideWidth = 46});

  final String title;
  final Widget? right;

  /// Lebar tiap sisi; diperbesar kalau [right] berisi lebih dari satu tombol.
  final double sideWidth;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        spacing: 8,
        children: [
          SizedBox(
            width: sideWidth,
            child: const Align(alignment: Alignment.centerLeft, child: AppBackButton()),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: AppText(
                  title,
                  style: AppFonts.heading(20, height: 30, color: AppColors.primaryDark),
                ),
              ),
            ),
          ),
          SizedBox(
            width: sideWidth,
            child: Align(alignment: Alignment.centerRight, child: right),
          ),
        ],
      ),
    );
  }
}

/// Judul di tengah untuk halaman tab, yang tidak punya tombol kembali.
class TabTitle extends StatelessWidget {
  const TabTitle(this.title, {super.key, this.right});

  final String title;
  final Widget? right;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 46),
    child: Row(
      spacing: 8,
      children: [
        const SizedBox(width: 46),
        Expanded(
          child: Semantics(
            header: true,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: AppText(
                title,
                style: AppFonts.heading(22, height: 32, color: AppColors.primaryDark),
              ),
            ),
          ),
        ),
        SizedBox(width: 46, child: right),
      ],
    ),
  );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.right});

  final String title;

  /// Keterangan atau tautan di kanan judul.
  final Widget? right;

  @override
  Widget build(BuildContext context) {
    final header = Semantics(
      header: true,
      child: AppText(title, style: AppFonts.heading(18, height: 26)),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: right == null
          ? header
          : Row(
              spacing: 8,
              children: [
                Expanded(child: header),
                right!,
              ],
            ),
    );
  }
}

typedef _Puzzle = ({
  double top,
  double? left,
  double? right,
  double size,
  double rotate,
  double opacity,
  Offset drift,
  int seconds,
});

const List<_Puzzle> _puzzles = [
  (
    top: -40,
    left: null,
    right: -50,
    size: 190,
    rotate: 18,
    opacity: 0.12,
    drift: Offset(18, 26),
    seconds: 9,
  ),
  (
    top: 400,
    left: -80,
    right: null,
    size: 200,
    rotate: -24,
    opacity: 0.09,
    drift: Offset(-22, 18),
    seconds: 11,
  ),
  (
    top: 760,
    left: null,
    right: -60,
    size: 150,
    rotate: 40,
    opacity: 0.08,
    drift: Offset(16, -22),
    seconds: 13,
  ),
];

class _FloatingPuzzles extends StatelessWidget {
  const _FloatingPuzzles();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          children: [
            for (final puzzle in _puzzles)
              Positioned(
                top: puzzle.top,
                left: puzzle.left,
                right: puzzle.right,
                child: _FloatingPuzzle(puzzle),
              ),
          ],
        ),
      ),
    );
  }
}

class _FloatingPuzzle extends StatefulWidget {
  const _FloatingPuzzle(this.puzzle);

  final _Puzzle puzzle;

  @override
  State<_FloatingPuzzle> createState() => _FloatingPuzzleState();
}

class _FloatingPuzzleState extends State<_FloatingPuzzle> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: Duration(seconds: widget.puzzle.seconds),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // pengguna yang mematikan animasi di HP-nya mendapat latar diam
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final puzzle = widget.puzzle;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = Curves.easeInOutSine.transform(_controller.value);
        return Transform.translate(
          offset: puzzle.drift * t,
          child: Transform.rotate(angle: (puzzle.rotate + t * 8) * math.pi / 180, child: child),
        );
      },
      child: RepaintBoundary(
        child: ImageFiltered(
          imageFilter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
          child: Image.asset(
            'assets/images/icons/puzzle_element.png',
            width: puzzle.size,
            height: puzzle.size,
            opacity: AlwaysStoppedAnimation(puzzle.opacity),
          ),
        ),
      ),
    );
  }
}
