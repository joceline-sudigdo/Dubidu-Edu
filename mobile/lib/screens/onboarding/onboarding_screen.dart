import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/app_icons.dart';
import '../../theme/app_theme.dart';
import '../../widgets/animated_number.dart';
import '../../widgets/app_text.dart';
import '../../widgets/primary_button.dart';

// angka-angka ini memakai ukuran piksel asli gambar puzzle (1254x1254)
const _canvas = 1254.0;
const _bodyWidth = 830.0;
const _visualHeight = 1230.0;
const _illustrationSize = 1050.0;
const _entryDistance = 900.0;
const _swipeThreshold = 60.0;

// x, y: posisi puzzle, diatur supaya tonjolannya pas masuk ke puzzle sebelumnya
typedef _Slide = ({String title, String body, double x, double y});

const List<_Slide> _slides = [
  (
    title: 'Temukan Pendamping yang Tepat',
    body: 'Sistem matching kami mencocokkan kebutuhan si kecil dengan shadow teacher paling sesuai — bukan sekadar berdasarkan lokasi.',
    x: 0,
    y: 0,
  ),
  (
    title: 'Terverifikasi & Terpercaya',
    body: 'Setiap shadow teacher melewati verifikasi berjenjang mulai dari identitas, sertifikat, hingga observasi agar kamu tenang.',
    x: 845,
    y: 50,
  ),
  (
    title: 'Pantau Setiap Kemajuan',
    body: 'Progress journal dan growth timeline membantu kamu melihat kemajuan si kecil dari waktu ke waktu.',
    x: 1635,
    y: 0,
  ),
];

const _smooth = Cubic(0.22, 1, 0.36, 1);

/// Melewati target sedikit lalu kembali (kekuatan 1.4).
class _BackOut extends Curve {
  const _BackOut();

  @override
  double transformInternal(double t) {
    final u = 1 - t;
    return 1 - u * u * (2.4 * u - 1.4);
  }
}

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onFinish});

  final VoidCallback onFinish;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with TickerProviderStateMixin {
  int _index = 0;
  double _dragX = 0;

  // kamera bergeser dari puzzle ke puzzle; satuannya posisi di kanvas
  late final _cameraX = AnimatedNumber(this, 0);
  late final _cameraY = AnimatedNumber(this, 0);

  // puzzle & ilustrasi pertama langsung tampil, sisanya masuk dari kanan
  late final _drops = [
    for (var i = 0; i < _slides.length; i++) AnimatedNumber(this, i == 0 ? 1 : 0),
  ];
  late final _pops = [
    for (var i = 0; i < _slides.length; i++) AnimatedNumber(this, i == 0 ? 1 : 0),
  ];

  bool get _isLast => _index == _slides.length - 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // semua gambar dimuat di awal supaya tidak berkedip saat digeser
    for (var i = 1; i <= _slides.length; i++) {
      precacheImage(AssetImage('assets/images/splash/onboarding/puzzle$i.png'), context);
      precacheImage(AssetImage('assets/images/splash/onboarding/onboard$i.png'), context);
    }
  }

  @override
  void dispose() {
    for (final value in [_cameraX, _cameraY, ..._drops, ..._pops]) {
      value.dispose();
    }
    super.dispose();
  }

  void _goTo(int target) {
    if (target < 0 || target >= _slides.length || target == _index) return;
    final previous = _index;
    setState(() => _index = target);

    const cameraTime = Duration(milliseconds: 900);
    _cameraX.moveTo(_slides[target].x, duration: cameraTime, curve: _smooth);
    _cameraY.moveTo(_slides[target].y, duration: cameraTime, curve: _smooth);

    for (var i = 1; i < _slides.length; i++) {
      final visible = target >= i;
      if (visible == (previous >= i)) continue;
      if (visible) {
        _drops[i].moveTo(
          1,
          delay: const Duration(milliseconds: 50),
          duration: const Duration(milliseconds: 1100),
          curve: _smooth,
        );
        _pops[i].moveTo(
          1,
          delay: const Duration(milliseconds: 350),
          duration: const Duration(milliseconds: 700),
          curve: const _BackOut(),
        );
      } else {
        _drops[i].moveTo(0, duration: const Duration(milliseconds: 500), curve: Curves.easeInCubic);
        _pops[i].moveTo(0, duration: const Duration(milliseconds: 220), curve: Curves.easeInCubic);
      }
    }
  }

  void _next() => _isLast ? widget.onFinish() : _goTo(_index + 1);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) => _dragX = 0,
        onHorizontalDragUpdate: (details) => _dragX += details.delta.dx,
        onHorizontalDragEnd: (_) {
          if (_dragX < -_swipeThreshold) _goTo(_index + 1);
          if (_dragX > _swipeThreshold) _goTo(_index - 1);
        },
        child: SafeArea(
          child: Column(
            children: [
              _buildSkip(),
              Expanded(child: _buildStage()),
              const SizedBox(height: 8),
              _buildText(),
              _buildDots(),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 20, 28, 12),
                child: PrimaryButton(
                  title: _isLast ? 'Mulai' : 'Lanjut',
                  icon: Feather.arrowRight,
                  onPressed: _next,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkip() {
    return Container(
      height: 48,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: _isLast
          ? null
          : TextButton(
              onPressed: widget.onFinish,
              child: AppText('Lewati', style: AppFonts.body(16, color: AppColors.textSecondary)),
            ),
    );
  }

  Widget _buildStage() {
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stage = constraints.biggest;
          final scale = math.min(
            stage.width * 0.84 / _bodyWidth,
            stage.height * 0.96 / _visualHeight,
          );

          return ClipRect(
            child: AnimatedBuilder(
              animation: Listenable.merge([_cameraX, _cameraY, ..._drops, ..._pops]),
              builder: (context, _) => Transform.translate(
                offset: Offset(-_cameraX.value * scale, -_cameraY.value * scale),
                child: Transform.scale(
                  scale: scale,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (var i = 0; i < _slides.length; i++)
                        _buildLayer(i, stage, _canvas, 'puzzle${i + 1}', 1),
                      for (var i = 0; i < _slides.length; i++)
                        _buildLayer(
                          i,
                          stage,
                          _illustrationSize,
                          'onboard${i + 1}',
                          math.max(0.55 + 0.45 * _pops[i].value.clamp(0.0, 1.0), 0.55),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLayer(int i, Size stage, double size, String image, double scale) {
    final drop = _drops[i].value;
    return Positioned(
      left: stage.width / 2 + _slides[i].x - size / 2,
      top: stage.height / 2 + _slides[i].y - size / 2,
      width: size,
      height: size,
      child: Opacity(
        opacity: (drop / 0.2).clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(_entryDistance * (1 - drop), 0),
          child: Transform.scale(
            scale: scale,
            child: Image.asset(
              'assets/images/splash/onboarding/$image.png',
              fit: BoxFit.contain,
              filterQuality: FilterQuality.medium,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildText() {
    // paling tinggi separuh layar; di HP kecil atau huruf besar sisanya bisa digulir
    final maxHeight = math.max(MediaQuery.sizeOf(context).height / 2, 190.0);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: 190, maxHeight: maxHeight),
      child: SingleChildScrollView(
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            // teks semua halaman ikut diukur supaya tingginya tetap dan tidak ada yang terpotong
            for (final slide in _slides)
              Visibility.maintain(visible: false, child: _SlideText(slide: slide)),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 550),
              reverseDuration: const Duration(milliseconds: 100),
              switchInCurve: const Interval(100 / 550, 1, curve: Curves.easeInOut),
              layoutBuilder: (current, previous) =>
                  Stack(alignment: Alignment.topCenter, children: [...previous, ?current]),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: AnimatedBuilder(
                  animation: animation,
                  builder: (context, child) => Transform.translate(
                    offset: Offset(0, 25 * (1 - animation.value)),
                    child: child,
                  ),
                  child: child,
                ),
              ),
              child: _SlideText(key: ValueKey(_index), slide: _slides[_index]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDots() {
    return Semantics(
      label: 'Halaman ${_index + 1} dari ${_slides.length}',
      child: SizedBox(
        height: 24,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            for (var i = 0; i < _slides.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: i == _index ? 28 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: i == _index ? AppColors.primary : AppColors.blueSoft,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SlideText extends StatelessWidget {
  const _SlideText({super.key, required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 42),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          AppText(
            slide.title,
            textAlign: TextAlign.center,
            style: AppFonts.heading(28, height: 36).copyWith(letterSpacing: -0.5),
          ),
          AppText(
            slide.body,
            textAlign: TextAlign.center,
            style: AppFonts.body(16, height: 24, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}
