/// 1250000 → "1.250.000"
String formatNumber(int value) =>
    value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');

/// 150000 → "Rp150.000"
String formatRupiah(int value) => 'Rp${formatNumber(value)}';

/// Nama tanpa gelar: "Sarah Aulia, S.Psi" → "Sarah Aulia"
String withoutTitle(String name) => name.split(',').first.trim();

String firstName(String name) => name.split(RegExp('[ ,]')).first;

/// 3200 → "3,2rb"
String formatCount(int value) {
  if (value < 1000) return '$value';
  return '${(value / 1000).toStringAsFixed(1).replaceFirst('.0', '').replaceFirst('.', ',')}rb';
}

/// Senin = indeks 0, sama dengan `DateTime.weekday - 1`.
const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];

const _months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String dayName(DateTime date) => _days[date.weekday - 1];

String monthName(DateTime date) => _months[date.month - 1];

/// "10 Agustus 2026"
String formatDate(DateTime date) => '${date.day} ${monthName(date)} ${date.year}';

/// "09:05"
String formatTime(DateTime date) =>
    '${'${date.hour}'.padLeft(2, '0')}:${'${date.minute}'.padLeft(2, '0')}';

/// "Hari Ini", "Kemarin", atau tanggalnya.
String relativeDay(DateTime date, {DateTime? now}) {
  final today = now ?? DateTime.now();
  final days = DateTime.utc(
    today.year,
    today.month,
    today.day,
  ).difference(DateTime.utc(date.year, date.month, date.day)).inDays;
  return switch (days) {
    0 => 'Hari Ini',
    1 => 'Kemarin',
    _ => formatDate(date),
  };
}
