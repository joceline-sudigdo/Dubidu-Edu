import 'package:flutter/widgets.dart';

/// Baris yang digeser ke samping sampai tepi layar, melewati jarak samping halaman.
/// Bayangan isinya ikut terlihat.
class EdgeScroll extends StatelessWidget {
  const EdgeScroll({super.key, required this.children, this.spacing = 10, this.gutter = 20});

  final List<Widget> children;
  final double spacing;

  /// Jarak dari tepi layar yang boleh dilewati.
  final double gutter;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      clipper: _Bleed(gutter),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(spacing: spacing, children: children),
      ),
    );
  }
}

class _Bleed extends CustomClipper<Rect> {
  const _Bleed(this.gutter);

  final double gutter;

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-gutter, -8, size.width + gutter, size.height + 24);

  @override
  bool shouldReclip(_Bleed oldClipper) => oldClipper.gutter != gutter;
}
