/// 1250000 → "1.250.000"
String formatNumber(int value) =>
    value.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');

/// 150000 → "Rp150.000"
String formatRupiah(int value) => 'Rp${formatNumber(value)}';

/// Nama tanpa gelar: "Sarah Aulia, S.Psi" → "Sarah Aulia"
String withoutTitle(String name) => name.split(',').first.trim();

String firstName(String name) => name.split(RegExp('[ ,]')).first;
