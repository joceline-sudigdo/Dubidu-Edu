import 'package:flutter/widgets.dart';

/// Memanggil [onVisible] setiap [child] mulai terlihat: saat pertama tampil, saat tabnya dibuka
/// lagi, dan saat kembali dari halaman lain di atasnya.
class OnVisible extends StatefulWidget {
  const OnVisible({super.key, required this.onVisible, required this.child});

  final VoidCallback onVisible;
  final Widget child;

  @override
  State<OnVisible> createState() => _OnVisibleState();
}

class _OnVisibleState extends State<OnVisible> {
  bool _visible = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Flutter mematikan ticker halaman yang tertutup
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_visible) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onVisible();
      });
    }
    _visible = visible;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
