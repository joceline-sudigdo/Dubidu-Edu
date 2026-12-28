import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme/app_theme.dart';

typedef _Piece = ({int image, double x, double y, double w, double h});

// posisi tiap puzzle di kotak logo (0-1), searah jarum jam mulai dari kuning atas
const List<_Piece> _pieces = [
  (image: 8, x: 0.2056, y: 0.0093, w: 0.3889, h: 0.3111),
  (image: 1, x: 0.5, y: 0.0204, w: 0.3444, h: 0.3111),
  (image: 2, x: 0.7, y: 0.187, w: 0.3, h: 0.3556),
  (image: 3, x: 0.6889, y: 0.4815, w: 0.3167, h: 0.3556),
  (image: 4, x: 0.45, y: 0.6704, w: 0.3944, h: 0.3167),
  (image: 5, x: 0.1333, y: 0.637, w: 0.4, h: 0.3611),
  (image: 6, x: 0.0056, y: 0.4037, w: 0.3278, h: 0.4),
  (image: 7, x: 0, y: 0.1204, w: 0.3333, h: 0.3611),
];

// urutan tumpukan dari paling bawah; puzzle-1 paling atas
const _paintOrder = [0, 7, 6, 5, 4, 3, 2, 1];

// sedikit diperbesar supaya tidak ada celah antar puzzle
const _pieceScale = 1.06;

const _letters = [
  ('D', AppColors.red),
  ('U', AppColors.green),
  ('B', AppColors.yellow),
  ('I', AppColors.primary),
  ('D', AppColors.red),
  ('U', AppColors.green),
];

// waktu dalam milidetik
const _pieceStagger = 110;
const _piecesDone = _pieceStagger * 8 + 350;
const _bearDelay = _piecesDone;
const _lettersDelay = _bearDelay + 450;
const _letterStagger = 110;
const _exitDelay = _lettersDelay + _letterStagger * 6 + 900;
const _total = _exitDelay + 350;

/// Animasi pembuka: puzzle merapat, beruang muncul, lalu tulisan DUBIDU.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onFinish});

  final VoidCallback onFinish;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _total),
  );

  static final _bearSpring = SpringSimulation(
    const SpringDescription(mass: 0.9, stiffness: 160, damping: 9),
    0,
    1,
    0,
  );
  static final _letterSpring = SpringSimulation(
    const SpringDescription(mass: 1, stiffness: 180, damping: 8),
    1.15,
    1,
    0,
  );

  @override
  void initState() {
    super.initState();
    _controller.forward().whenComplete(() {
      if (mounted) widget.onFinish();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  double get _now => _controller.value * _total;

  double _progress(int start, int duration) => ((_now - start) / duration).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    final logo = math.min(MediaQuery.sizeOf(context).width * 0.72, 340.0);

    return Scaffold(
      body: Semantics(
        label: 'DUBIDU',
        excludeSemantics: true,
        child: Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final exit = 1 - _progress(_exitDelay, 350);
              return Opacity(
                opacity: exit,
                child: Transform.scale(
                  scale: 1 + (1 - exit) * 0.08,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox.square(dimension: logo, child: _buildLogo(logo)),
                      SizedBox(height: logo * 0.1),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final (index, letter) in _letters.indexed)
                            _buildLetter(index, letter.$1, letter.$2, logo * 0.23),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildLogo(double logo) {
    final ring = Curves.easeOutCubic.transform(_progress(0, _piecesDone));
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: Transform.rotate(
            angle: -120 * (1 - ring) * math.pi / 180,
            child: Stack(
              clipBehavior: Clip.none,
              children: [for (final index in _paintOrder) _buildPiece(index, logo)],
            ),
          ),
        ),
        _buildBear(logo),
      ],
    );
  }

  Widget _buildPiece(int index, double logo) {
    final piece = _pieces[index];
    final p = Curves.easeOutCubic.transform(_progress(index * _pieceStagger, 650));
    final width = piece.w * logo * _pieceScale;
    final height = piece.h * logo * _pieceScale;
    final centerX = (piece.x + piece.w / 2) * logo;
    final centerY = (piece.y + piece.h / 2) * logo;

    return Positioned(
      left: centerX - width / 2,
      top: centerY - height / 2,
      width: width,
      height: height,
      child: Opacity(
        opacity: math.min(p * 2, 1),
        child: Transform.translate(
          offset: Offset((logo / 2 - centerX) * 0.6, (logo / 2 - centerY) * 0.6) * (1 - p),
          child: Transform.rotate(
            angle: (1 - p) * -25 * math.pi / 180,
            child: Transform.scale(
              scale: 0.6 + p * 0.4,
              child: Image.asset(
                'assets/images/splash/puzzles/puzzle-${piece.image}.png',
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBear(double logo) {
    final elapsed = _now - _bearDelay;
    final p = elapsed <= 0 ? 0.0 : _bearSpring.x(elapsed / 1000);
    final width = logo * 0.63;
    final height = width * (2100 / 2357);

    return Positioned(
      left: logo * 0.515 - width / 2,
      top: logo * 0.5 - height / 2,
      width: width,
      height: height,
      child: Opacity(
        opacity: (p * 3).clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - p) * 30),
          child: Transform.scale(
            scale: p,
            child: Image.asset('assets/images/splash/bear.png', fit: BoxFit.contain),
          ),
        ),
      ),
    );
  }

  Widget _buildLetter(int index, String char, Color color, double size) {
    final elapsed = _now - (_lettersDelay + index * _letterStagger);
    final p = switch (elapsed) {
      <= 0 => 0.0,
      < 180 => 1.15 * Curves.easeOutQuad.transform(elapsed / 180),
      _ => _letterSpring.x((elapsed - 180) / 1000),
    };
    final depth = size * 0.05;

    Text layer(Color color, [List<Shadow>? shadows]) => Text(
      char,
      textScaler: TextScaler.noScaling,
      style: AppFonts.logo(size, height: size * 1.25, color: color).copyWith(shadows: shadows),
    );

    // efek clay: bayangan lembut, sisi bawah lebih gelap, kilap tipis di atas
    return Opacity(
      opacity: math.min(p * 2, 1),
      child: Transform.translate(
        offset: Offset(0, (1 - math.min(p, 1)) * 24),
        child: Transform.scale(
          scale: 0.4 + p * 0.6,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              layer(color, const [
                Shadow(color: Color(0x4722324A), offset: Offset(0, 8), blurRadius: 12),
              ]),
              Positioned(top: depth, child: layer(Color.lerp(color, Colors.black, 0.28)!)),
              Positioned(top: -depth * 0.6, child: layer(Color.lerp(color, Colors.white, 0.55)!)),
              layer(color),
            ],
          ),
        ),
      ),
    );
  }
}
