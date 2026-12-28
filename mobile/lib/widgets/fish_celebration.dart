import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import 'app_text.dart';
import 'primary_button.dart';

const fishImage = AssetImage('assets/images/icons/ikan.png');

/// Perayaan saat mendapat ikan (poin).
Future<void> showFishCelebration(BuildContext context, int amount, String title) =>
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup',
      barrierColor: const Color(0x801E3250),
      transitionDuration: const Duration(milliseconds: 150),
      pageBuilder: (context, _, _) => _Celebration(amount: amount, title: title),
    );

class _Celebration extends StatefulWidget {
  const _Celebration({required this.amount, required this.title});

  final int amount;
  final String title;

  @override
  State<_Celebration> createState() => _CelebrationState();
}

class _CelebrationState extends State<_Celebration> with TickerProviderStateMixin {
  static const _rainLength = 3000;

  late final _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
  late final _wiggle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: 0.5,
  );
  late final _rain = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _rainLength),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pop.value = 1;
      return;
    }
    _pop.forward();
    _wiggle.repeat(reverse: true);
    _rain.forward();
  }

  @override
  void dispose() {
    _pop.dispose();
    _wiggle.dispose();
    _rain.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _rain,
              builder: (context, _) => Stack(
                children: [
                  if (_rain.isAnimating)
                    for (var i = 0; i < 14; i++) _buildFish(i, size),
                ],
              ),
            ),
          ),
        ),
        Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: AnimatedBuilder(
              animation: _pop,
              builder: (context, child) => Opacity(
                opacity: Curves.easeOut.transform(_pop.value),
                child: Transform.translate(
                  offset: Offset(0, 30 * (1 - Curves.easeOutCubic.transform(_pop.value))),
                  child: child,
                ),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: _buildCard(context),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Ikan kecil yang melompat dari bawah; posisi dan arahnya dibedakan dari urutannya.
  Widget _buildFish(int i, Size screen) {
    final delay = i * 90 % 700;
    final length = 1600 + i * 53 % 700;
    final raw = ((_rain.value * _rainLength - delay) / length).clamp(0.0, 1.0);
    final t = Curves.easeOutQuad.transform(raw);
    final side = i.isOdd ? 1 : -1;
    final size = 26.0 + i * 7 % 22;
    return Positioned(
      left: i * 37 % 100 / 100 * screen.width + side * (30 + i * 13 % 60) * t,
      top: screen.height + 40 - t * screen.height * 0.9,
      child: Opacity(
        opacity: t < 0.85 ? 1 : (1 - t) / 0.15,
        child: Transform.rotate(
          angle: side * t * math.pi,
          child: Image(image: fishImage, width: size, height: size * 0.67),
        ),
      ),
    );
  }

  Widget _buildCard(BuildContext context) {
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Container(
          margin: const EdgeInsets.only(top: 60),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            boxShadow: AppShadow.clay,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 78, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  AppText(
                    '+${widget.amount} Ikan',
                    textAlign: TextAlign.center,
                    style: AppFonts.heading(32, height: 40, color: AppColors.primary),
                  ),
                  AppText(
                    widget.title,
                    textAlign: TextAlign.center,
                    style: AppFonts.heading(18, height: 26),
                  ),
                  const AppText(
                    'Kumpulkan terus ikanmu dan tukar dengan hadiah menarik di Doobie Rewards.',
                    textAlign: TextAlign.center,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 4),
                  PrimaryButton(title: 'Asik! 🎉', onPressed: () => Navigator.of(context).pop()),
                ],
              ),
            ),
          ),
        ),
        AnimatedBuilder(
          animation: Listenable.merge([_pop, _wiggle]),
          builder: (context, child) => Transform.rotate(
            angle: (_wiggle.value * 2 - 1) * 8 * math.pi / 180,
            child: Transform.scale(scale: Curves.easeOutBack.transform(_pop.value), child: child),
          ),
          child: Container(
            width: 130,
            height: 130,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.yellowSoft,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
            ),
            child: const Image(image: fishImage, width: 96, height: 64),
          ),
        ),
      ],
    );
  }
}
