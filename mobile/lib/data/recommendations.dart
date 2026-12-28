enum RecommendationKind { rumah, sekolah, teacher, terapi, asesmen }

/// Satu saran psikolog setelah konsultasi.
class Recommendation {
  const Recommendation(this.title, this.detail, this.kind);

  /// Saran pilihan diberi penjelasan; saran yang ditulis bebas tampil apa adanya.
  factory Recommendation.of(String title) =>
      _known.where((known) => known.title.toLowerCase() == title.toLowerCase()).firstOrNull ??
      Recommendation(title, '', RecommendationKind.rumah);

  final String title;
  final String detail;
  final RecommendationKind kind;
}

/// Saran yang bisa dipilih psikolog.
final recommendationTitles = [for (final known in _known) known.title];

const _known = [
  Recommendation(
    'Lanjutkan shadow teacher',
    'Pendampingan yang berjalan sudah tepat, lanjutkan secara konsisten.',
    RecommendationKind.teacher,
  ),
  Recommendation(
    'Butuh shadow teacher',
    'Anak akan terbantu dengan pendamping di sekolah. Cari teacher yang cocok di Dubidu.',
    RecommendationKind.teacher,
  ),
  Recommendation(
    'Terapi wicara',
    'Latihan bersama terapis wicara untuk kemampuan bicara dan bahasa.',
    RecommendationKind.terapi,
  ),
  Recommendation(
    'Terapi okupasi',
    'Latihan motorik dan sensori bersama terapis okupasi.',
    RecommendationKind.terapi,
  ),
  Recommendation(
    'Asesmen lanjutan',
    'Pemeriksaan lebih lengkap untuk memastikan kondisi anak.',
    RecommendationKind.asesmen,
  ),
  Recommendation(
    'Jadwal bergambar di rumah',
    'Buat jadwal harian bergambar agar rutinitas lebih mudah ditebak anak.',
    RecommendationKind.rumah,
  ),
  Recommendation(
    'Latihan fokus bertahap',
    'Mulai dari 5 menit dengan timer visual, tambah perlahan setiap minggu.',
    RecommendationKind.rumah,
  ),
];
