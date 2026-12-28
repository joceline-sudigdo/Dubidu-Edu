import 'package:material_ui/material_ui.dart';

/// Permukaan yang bisa diketuk: meredup saat ditekan, bisa dipilih lewat keyboard.
class Tappable extends StatefulWidget {
  const Tappable({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.checked,
    this.selected,
    this.expanded,
    this.borderRadius = const BorderRadius.all(Radius.circular(20)),
  });

  final VoidCallback? onTap;
  final Widget child;

  /// Dibacakan pembaca layar menggantikan isi [child].
  final String? label;

  /// Diisi untuk kotak centang.
  final bool? checked;

  /// Diisi untuk pilihan tunggal.
  final bool? selected;

  /// Diisi untuk judul yang bisa dibuka-tutup.
  final bool? expanded;
  final BorderRadius borderRadius;

  @override
  State<Tappable> createState() => _TappableState();
}

class _TappableState extends State<Tappable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final choice = widget.checked != null || widget.selected != null;
    return MergeSemantics(
      child: Semantics(
        button: !choice,
        enabled: widget.onTap != null,
        label: widget.label,
        checked: widget.checked ?? widget.selected,
        inMutuallyExclusiveGroup: widget.selected != null ? true : null,
        expanded: widget.expanded,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            ExcludeSemantics(
              excluding: widget.label != null,
              child: AnimatedOpacity(
                opacity: _pressed ? 0.8 : 1,
                duration: const Duration(milliseconds: 80),
                child: widget.child,
              ),
            ),
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  onTap: widget.onTap,
                  onHighlightChanged: (value) => setState(() => _pressed = value),
                  borderRadius: widget.borderRadius,
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
