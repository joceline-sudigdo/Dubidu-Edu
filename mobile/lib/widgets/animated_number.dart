import 'package:flutter/animation.dart';

/// Angka yang bergerak dari nilainya sekarang ke nilai baru, dengan jeda sendiri.
/// Aman dipanggil lagi saat masih bergerak: gerakan berlanjut dari posisi terakhir.
class AnimatedNumber extends Animation<double> with AnimationWithParentMixin<double> {
  AnimatedNumber(TickerProvider vsync, double initial)
    : _from = initial,
      _to = initial,
      parent = AnimationController(vsync: vsync, value: 1);

  @override
  final AnimationController parent;

  double _from;
  double _to;
  Curve _curve = Curves.linear;

  @override
  double get value => _from + (_to - _from) * _curve.transform(parent.value);

  void jumpTo(double target) {
    _from = _to = target;
    parent.value = 1;
  }

  void moveTo(
    double target, {
    required Duration duration,
    Duration delay = Duration.zero,
    Curve curve = Curves.linear,
  }) {
    final total = duration + delay;
    _from = value;
    _to = target;
    _curve = Interval(delay.inMicroseconds / total.inMicroseconds, 1, curve: curve);
    parent
      ..duration = total
      ..forward(from: 0);
  }

  void dispose() => parent.dispose();
}
