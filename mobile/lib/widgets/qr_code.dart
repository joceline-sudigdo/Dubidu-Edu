import 'package:barcode/barcode.dart';
import 'package:flutter/widgets.dart';

/// Kode QR hitam putih dengan tepi kosong, supaya mudah dipindai.
class QrCode extends StatelessWidget {
  const QrCode(this.data, {super.key, required this.label, this.size = 236});

  final String data;

  /// Dibacakan pembaca layar.
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    image: true,
    child: CustomPaint(size: Size.square(size), painter: _QrPainter(data)),
  );
}

class _QrPainter extends CustomPainter {
  const _QrPainter(this.data);

  static const _quietZone = 12.0;

  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFFFFFFF));
    final paint = Paint()
      ..color = const Color(0xFF000000)
      ..isAntiAlias = false; // tanpa garis tipis di antara kotak
    final side = size.width - 2 * _quietZone;
    for (final element in Barcode.qrCode().make(data, width: side, height: side)) {
      if (element is BarcodeBar && element.black) {
        canvas.drawRect(
          Rect.fromLTWH(
            _quietZone + element.left,
            _quietZone + element.top,
            element.width,
            element.height,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter oldDelegate) => oldDelegate.data != data;
}
