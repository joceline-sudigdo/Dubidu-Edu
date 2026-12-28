import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_icons.dart';
import '../theme/app_theme.dart';
import 'animated_number.dart';
import 'app_text.dart';

/// Tab bawah. Sebagian besar memakai ikon gambar; Verifikasi memakai ikon huruf.
enum AppTab {
  beranda('Beranda', image: 'home'),
  chat('Chat', image: 'chat'),
  jadwal('Jadwal', image: 'jadwal'),
  riwayat('Riwayat', image: 'riwayat'),
  verifikasi('Verifikasi', icon: Mci.shieldCheckOutline, activeIcon: Mci.shieldCheck),
  komunitas('Komunitas', image: 'community');

  const AppTab(this.label, {this.image, this.icon, this.activeIcon});

  final String label;
  final String? image;
  final IconData? icon;
  final IconData? activeIcon;
}

const _radius = 28.0;
const _line = 4.0;
const _inactive = Color(0xFF4A5568);

class RoleTabBar extends StatefulWidget {
  const RoleTabBar({super.key, required this.tabs, required this.index, required this.onSelect});

  final List<AppTab> tabs;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  State<RoleTabBar> createState() => _RoleTabBarState();
}

class _RoleTabBarState extends State<RoleTabBar> with TickerProviderStateMixin {
  // ujung kiri & kanan garis (satuan: urutan tab), digerakkan terpisah supaya jalannya seperti cacing
  late final _start = AnimatedNumber(this, widget.index.toDouble());
  late final _end = AnimatedNumber(this, widget.index.toDouble());

  @override
  void didUpdateWidget(RoleTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    final target = widget.index.toDouble();
    if (target > _end.value) {
      _lead(_end, target);
      _trail(_start, target);
    } else if (target < _start.value) {
      _lead(_start, target);
      _trail(_end, target);
    } else {
      // diketuk saat garis masih bergerak
      _lead(_start, target);
      _lead(_end, target);
    }
  }

  void _lead(AnimatedNumber edge, double target) =>
      edge.moveTo(target, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);

  void _trail(AnimatedNumber edge, double target) => edge.moveTo(
    target,
    delay: const Duration(milliseconds: 110),
    duration: const Duration(milliseconds: 340),
    curve: Curves.easeInOutCubic,
  );

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(_radius)),
        boxShadow: AppShadow.clay,
      ),
      child: CustomPaint(
        painter: _IndicatorPainter(start: _start, end: _end, count: widget.tabs.length),
        child: Padding(
          padding: EdgeInsets.only(bottom: math.max(MediaQuery.paddingOf(context).bottom, 10)),
          child: Material(
            type: MaterialType.transparency,
            child: Row(
              children: [
                for (final (index, tab) in widget.tabs.indexed)
                  Expanded(
                    child: _TabItem(
                      tab: tab,
                      selected: index == widget.index,
                      onTap: () => widget.onSelect(index),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({required this.tab, required this.selected, required this.onTap});

  final AppTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : _inactive;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              if (tab.image != null)
                Image.asset(
                  'assets/images/icons/${tab.image}${selected ? '-active' : ''}.png',
                  width: 28,
                  height: 28,
                  gaplessPlayback: true,
                )
              else
                Icon(selected ? tab.activeIcon : tab.icon, size: 28, color: color),
              AppText(tab.label, maxLines: 1, style: AppFonts.body(13, height: 22, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}

class _IndicatorPainter extends CustomPainter {
  _IndicatorPainter({required this.start, required this.end, required this.count})
    : super(repaint: Listenable.merge([start, end]));

  final Animation<double> start;
  final Animation<double> end;
  final int count;

  @override
  void paint(Canvas canvas, Size size) {
    final tabWidth = size.width / count;
    final rect = Rect.fromLTRB(start.value * tabWidth, 0, (end.value + 1) * tabWidth, _radius);

    // lengkungan sudut baru muncul setelah ujung belakang garis sampai di tab pojok
    final left = 1 - (end.value / 0.6).clamp(0.0, 1.0);
    final right = ((start.value - (count - 1.6)) / 0.6).clamp(0.0, 1.0);

    double outer(double curve) => 2 + (_radius - 2) * curve;
    // sisi yang lurus berhenti di tebal garis; sisi melengkung turun sampai bawah
    double foot(double curve) => curve == 0 ? _line : _radius;

    // satu bentuk utuh: tepi luar dari kiri ke kanan, lalu tepi dalam kembali ke kiri
    final innerLeft = rect.left + _line * left;
    final innerRight = rect.right - _line * right;
    final innerLeftX = math.max(outer(left) - _line * left, 0.0);
    final innerLeftY = math.max(outer(left) - _line, 0.0);
    final innerRightX = math.max(outer(right) - _line * right, 0.0);
    final innerRightY = math.max(outer(right) - _line, 0.0);

    final path = Path()
      ..moveTo(rect.left, foot(left))
      ..lineTo(rect.left, outer(left))
      ..arcToPoint(Offset(rect.left + outer(left), 0), radius: Radius.circular(outer(left)))
      ..lineTo(rect.right - outer(right), 0)
      ..arcToPoint(Offset(rect.right, outer(right)), radius: Radius.circular(outer(right)))
      ..lineTo(rect.right, foot(right))
      ..lineTo(innerRight, foot(right))
      ..lineTo(innerRight, _line + innerRightY);
    if (innerRightY > 0) {
      path.arcToPoint(
        Offset(innerRight - innerRightX, _line),
        radius: Radius.elliptical(innerRightX, innerRightY),
        clockwise: false,
      );
    }
    path.lineTo(innerLeft + (innerLeftY > 0 ? innerLeftX : 0), _line);
    if (innerLeftY > 0) {
      path.arcToPoint(
        Offset(innerLeft, _line + innerLeftY),
        radius: Radius.elliptical(innerLeftX, innerLeftY),
        clockwise: false,
      );
    }
    path
      ..lineTo(innerLeft, foot(left))
      ..close();

    canvas.drawPath(path, Paint()..color = AppColors.primary);
  }

  @override
  bool shouldRepaint(_IndicatorPainter oldDelegate) => oldDelegate.count != count;
}
