final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

const minPasswordLength = 8;

bool isEmail(String value) => _email.hasMatch(value.trim());

/// Pesan untuk kolom "Email atau nomor HP", atau `null` kalau formatnya benar.
String? contactError(String value) {
  final v = value.trim();
  if (v.isEmpty) return 'Email atau nomor HP wajib diisi.';
  if (v.contains('@')) {
    return isEmail(v) ? null : 'Format email belum benar, contoh: nama@email.com.';
  }
  if (v.contains(RegExp(r'[^\d+\s-]'))) return 'Nomor HP hanya boleh berisi angka.';
  final digits = v.replaceAll(RegExp(r'\D'), '');
  if (digits.length < 9 || digits.length > 15) {
    return 'Nomor HP harus 9–15 digit, contoh: 081234567890.';
  }
  return null;
}

String? requiredError(String value, String label, {int min = 1}) {
  final v = value.trim();
  if (v.isEmpty) return '$label wajib diisi.';
  if (v.length < min) return '$label minimal $min karakter.';
  return null;
}
