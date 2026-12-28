import '../utils/format.dart';
import 'report.dart';

/// Aspek yang dinilai di laporan mingguan.
const weeklyAspects = [
  'Fokus & Konsentrasi',
  'Komunikasi Verbal & Isyarat',
  'Interaksi Sosial',
  'Kemandirian & Rutinitas',
  'Regulasi Emosi',
  'Kemampuan Akademik',
];

enum Recommendation {
  continueRoutine('Lanjutkan Sesi Rutin'),
  psychologist('Rujuk ke Psikolog'),
  reduce('Kurangi Frekuensi'),
  finished('Program Selesai');

  const Recommendation(this.label);

  final String label;
}

/// Laporan mingguan sebagai pesan chat ke orang tua. Bagian yang kosong tidak ikut ditulis.
String weeklyMessage({
  required String childName,
  required DateTime date,
  required String note,
  required List<String> improved,
  required String summary,
  required List<String> attention,
  required String homeTip,
  required Map<String, int> ratings,
}) => _join([
  'LAPORAN MINGGUAN $childName\n${formatLongDate(date)}',
  'Catatan observasi:\n$note',
  _section('Yang meningkat', improved, summary),
  _section('Perlu perhatian', attention, homeTip.isEmpty ? '' : 'Tips di rumah: $homeTip'),
  _section('Penilaian aspek', [
    for (final aspect in weeklyAspects)
      if (ratings[aspect] case final rating?) '$aspect: $rating/5',
  ]),
]);

/// Laporan akhir sebagai pesan chat ke orang tua.
String finalMessage({
  required String childName,
  required DateTime date,
  required String highlight,
  required String summary,
  required List<AspectGrowth> growth,
  required String closing,
  required Recommendation recommendation,
  required String recommendationNote,
}) => _join([
  'LAPORAN AKHIR PENDAMPINGAN $childName\n${formatLongDate(date)}',
  _section('Ringkasan', const [], [highlight, summary].where((text) => text.isNotEmpty).join('\n')),
  _section('Sesi awal dan sesi akhir', [
    for (final aspect in growth) '${aspect.label}: ${growthLabel(aspect)}',
  ]),
  'Catatan penutup:\n$closing',
  _section('Rekomendasi lanjutan', [recommendation.label], recommendationNote),
]);

/// "2.0 ke 4.0"
String growthLabel(AspectGrowth aspect) =>
    '${aspect.start.toStringAsFixed(1)} ke ${aspect.now.toStringAsFixed(1)}';

String _join(List<String> sections) => sections.where((section) => section.isNotEmpty).join('\n\n');

String _section(String title, List<String> points, [String text = '']) {
  if (points.isEmpty && text.isEmpty) return '';
  return ['$title:', for (final point in points) '• $point', if (text.isNotEmpty) text].join('\n');
}
