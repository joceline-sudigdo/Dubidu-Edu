import 'package:flutter/widgets.dart';

/// Animasi kecil yang berulang terus. Diam kalau pengguna mematikan animasi di HP-nya.
class Looping extends StatefulWidget {
  const Looping({
    super.key,
    required this.duration,
    required this.builder,
    this.reverse = false,
    this.child,
  });

  final Duration duration;

  /// Bolak-balik, bukan mengulang dari awal.
  final bool reverse;

  /// `t` dari 0 sampai 1.
  final Widget Function(BuildContext context, double t, Widget? child) builder;
  final Widget? child;

  @override
  State<Looping> createState() => _LoopingState();
}

class _LoopingState extends State<Looping> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, duration: widget.duration);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.reset();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: widget.reverse);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) => widget.builder(context, _controller.value, child),
    child: widget.child,
  );
}
