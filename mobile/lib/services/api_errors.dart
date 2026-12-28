/// Pesan kesalahan. Semua yang tampil ke pengguna harus berbahasa Indonesia.
library;

const offlineMessage = 'Tidak bisa terhubung ke server. Periksa koneksi internetmu.';
const timeoutMessage = 'Server sedang lambat merespons. Coba lagi sebentar lagi.';
const _genericMessage = 'Terjadi kesalahan. Coba lagi.';

class ApiException implements Exception {
  const ApiException(this.status, this.message);

  /// 0 = tidak sampai ke server.
  final int status;
  final String message;

  @override
  String toString() => message;
}

/// Pesan yang aman ditampilkan ke pengguna.
String errorMessage(Object error) =>
    error is ApiException ? toIndonesian(error.message) ?? _genericMessage : _genericMessage;

/// Pesan dari balasan server yang gagal.
String messageFromResponse(int status, Object? data) {
  final fallback = status >= 502 && status <= 504 ? timeoutMessage : _genericMessage;
  if (data is! Map) return fallback;
  if (data['details'] case [final Map first, ...]) {
    final field =
        first['field'] ?? (first['path'] is List ? (first['path'] as List).join('.') : '');
    if (first['message'] case final String message when message.isNotEmpty) {
      return translateIssue(message, '$field');
    }
  }
  return toIndonesian(data['error']) ?? fallback;
}

// nama field dari server → sebutan yang dimengerti pengguna
const _fieldLabels = {
  'text': 'Tulisan',
  'content': 'Isi',
  'caption': 'Keterangan',
  'body': 'Isi pesan',
  'message': 'Pesan',
  'email': 'Email',
  'password': 'Kata sandi',
  'newPassword': 'Kata sandi baru',
  'phone': 'Nomor HP',
  'name': 'Nama',
  'fullName': 'Nama lengkap',
  'nickname': 'Nama panggilan',
  'birthDate': 'Tanggal lahir',
  'amount': 'Jumlah',
  'rating': 'Rating',
  'comment': 'Komentar',
  'reason': 'Alasan',
  'code': 'Kode',
};

/// Pesan validasi dari server (zod, bahasa Inggris) → kalimat bahasa Indonesia.
String translateIssue(String message, [String field = '']) {
  final key = field.split('.').last;
  final label = _fieldLabels[key] ?? (key.isEmpty ? 'Data' : 'Isian');
  final number = RegExp(r'\d+').stringMatch(message);
  final m = message.toLowerCase();
  final unit = m.contains('string')
      ? ' karakter'
      : m.contains('array')
      ? ' item'
      : '';

  if (m.contains('too small')) return '$label minimal $number$unit.';
  if (m.contains('too big')) return '$label maksimal $number$unit.';
  if (m.contains('email')) return 'Format email tidak valid.';
  if (m.contains('url')) return 'Format tautan tidak valid.';
  if (m.contains('received undefined') || m.contains('required')) return '$label wajib diisi.';
  if (m.contains('invalid option') || m.contains('invalid enum')) {
    return 'Pilihan ${label.toLowerCase()} tidak valid.';
  }
  if (m.contains('date')) return 'Format tanggal tidak valid.';
  if (m.contains('invalid')) return '$label tidak valid.';
  return toIndonesian(message) ?? '$label tidak valid.';
}

// pesan teknis berbahasa Inggris yang sering muncul (jaringan, upload, server)
final _english = <(RegExp, String)>[
  (RegExp('timeout|timed out', caseSensitive: false), timeoutMessage),
  (
    RegExp('file too large|payload too large|request entity too large', caseSensitive: false),
    'Ukuran file terlalu besar (maks. 4 MB).',
  ),
  (
    RegExp('unexpected field|too many files', caseSensitive: false),
    'File yang dipilih tidak sesuai. Coba pilih ulang.',
  ),
  (
    RegExp('unauthorized|jwt|token', caseSensitive: false),
    'Sesi login berakhir. Silakan masuk lagi.',
  ),
  (
    RegExp('forbidden|permission', caseSensitive: false),
    'Kamu tidak punya akses untuk melakukan ini.',
  ),
  (RegExp('not found', caseSensitive: false), 'Data tidak ditemukan.'),
  (
    RegExp('internal server error|something went wrong', caseSensitive: false),
    'Terjadi kesalahan di server. Coba lagi nanti.',
  ),
];

// kata Inggris yang menandakan pesan belum diterjemahkan
final _looksEnglish = RegExp(
  r'\b(the|is|are|expected|invalid|failed|error|cannot|could not|unable|must|should|please|received|unexpected|not)\b',
  caseSensitive: false,
);

/// Pesan yang sudah berbahasa Indonesia dikembalikan apa adanya.
String? toIndonesian(Object? message) {
  if (message is! String || message.trim().isEmpty) return null;
  for (final (pattern, text) in _english) {
    if (pattern.hasMatch(message)) return text;
  }
  return _looksEnglish.hasMatch(message) ? _genericMessage : message;
}
