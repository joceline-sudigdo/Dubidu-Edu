import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../utils/format.dart';

typedef PdfSection = ({
  String title,
  List<(String, String)> rows,
  List<String> paragraphs,
  List<String> bullets,
});

PdfSection pdfSection(
  String title, {
  List<(String, String)> rows = const [],
  List<String> paragraphs = const [],
  List<String> bullets = const [],
}) => (title: title, rows: rows, paragraphs: paragraphs, bullets: bullets);

/// Diganti di pengujian.
final pdfSaverProvider = Provider((ref) => const PdfSaver());

class PdfSaver {
  const PdfSaver();

  Future<void> save(Uint8List bytes, String filename) async {
    // Android: dialog cetak bawaan berisi pilihan "Simpan sebagai PDF"
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      await Printing.layoutPdf(name: filename, onLayout: (_) => bytes);
    } else {
      await Printing.sharePdf(bytes: bytes, filename: filename);
    }
  }
}

/// "Report Card Elisya" → "Dubidu_Report_Card_Elisya_2026-11-01.pdf"
String pdfFilename(String title, DateTime date) {
  final slug = title.replaceAll(RegExp('[^A-Za-z0-9]+'), '_').replaceAll(RegExp(r'^_+|_+$'), '');
  return 'Dubidu_${slug}_${date.toIso8601String().substring(0, 10)}.pdf';
}

/// Dokumen A4 bergaya Dubidu.
Future<Uint8List> buildPdf(String title, String subtitle, List<PdfSection> sections) async {
  Future<pw.Font> font(String name) async =>
      pw.Font.ttf(await rootBundle.load('assets/fonts/$name.ttf'));
  final [regular, bold, heading] = await Future.wait([
    font('Lato_400Regular'),
    font('Lato_700Bold'),
    font('Poppins_700Bold'),
  ]);

  const ink = PdfColor.fromInt(0xFF22324A);
  const blue = PdfColor.fromInt(0xFF3D7ABD);
  const darkBlue = PdfColor.fromInt(0xFF1E528A);
  const line = PdfColor.fromInt(0xFFE3EAF3);
  const gray = PdfColor.fromInt(0xFF6B7A90);
  const body = pw.TextStyle(fontSize: 10.5, lineSpacing: 4, color: ink);

  final document = pw.Document(
    title: _printable(title),
    author: 'Dubidu',
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(36),
      footer: (context) => pw.Center(
        child: pw.Text(
          'Dokumen ini dibuat otomatis oleh aplikasi Dubidu · ${formatDate(DateTime.now())} · '
          '${context.pageNumber}/${context.pagesCount}',
          style: const pw.TextStyle(fontSize: 8, color: gray),
        ),
      ),
      build: (context) => [
        pw.Container(
          width: double.infinity,
          margin: const pw.EdgeInsets.only(bottom: 18),
          padding: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: pw.BoxDecoration(color: blue, borderRadius: pw.BorderRadius.circular(12)),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'DUBIDU',
                style: pw.TextStyle(
                  font: bold,
                  fontSize: 10,
                  letterSpacing: 2,
                  color: PdfColors.white,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                _printable(title),
                style: pw.TextStyle(font: heading, fontSize: 18, color: PdfColors.white),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                _printable(subtitle),
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.white),
              ),
            ],
          ),
        ),
        for (final section in sections) ...[
          pw.Text(
            _printable(section.title),
            style: pw.TextStyle(font: heading, fontSize: 12.5, color: darkBlue),
          ),
          pw.SizedBox(height: 6),
          for (final (label, value) in section.rows)
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 5),
              decoration: const pw.BoxDecoration(
                border: pw.Border(bottom: pw.BorderSide(color: line)),
              ),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(_printable(label), style: body),
                  pw.SizedBox(width: 16),
                  pw.Expanded(
                    child: pw.Text(
                      _printable(value),
                      textAlign: pw.TextAlign.right,
                      style: body.copyWith(font: bold),
                    ),
                  ),
                ],
              ),
            ),
          for (final text in section.bullets)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 3),
              child: pw.Text('•  ${_printable(text)}', style: body),
            ),
          for (final text in section.paragraphs)
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: pw.Text(_printable(text), style: body),
            ),
          pw.SizedBox(height: 14),
        ],
      ],
    ),
  );
  return document.save();
}

/// Tanpa emoji dan simbol yang tidak ada di huruf dokumen.
String _printable(String text) => String.fromCharCodes(
  text.runes.where((rune) => rune < 0x2190 || (rune >= 0xFB00 && rune < 0xFE00)),
).trim();
