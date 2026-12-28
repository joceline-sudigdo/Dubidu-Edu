/// Rekomendasi psikolog atas pendaftar shadow teacher. Keputusan akhirnya di admin.
enum Verdict {
  verified('Verified'),
  revision('Perlu Perbaikan'),
  rejected('Ditolak');

  const Verdict(this.label);

  final String label;
}

typedef Assessment = ({Verdict verdict, List<String> issues, String note});

class ApplicantDocument {
  ApplicantDocument.fromJson(Map<String, dynamic> json)
    : label = json['label'] as String,
      uploaded = json['uploaded'] as bool,
      url = json['url'] as String?;

  final String label;
  final bool uploaded;
  final String? url;

  bool get isPdf => RegExp(r'\.pdf($|\?)', caseSensitive: false).hasMatch(url ?? '');

  /// Catatan kekurangan untuk dokumen ini.
  String get issue => uploaded ? '$label tidak jelas / perlu diperbarui' : '$label belum diunggah';
}

/// Catatan kekurangan di luar dokumen.
const generalIssues = [
  'Pengalaman belum relevan',
  'Perlu interview ulang',
  'Data diri tidak lengkap',
];

/// Pendaftar shadow teacher yang menunggu verifikasi.
class Applicant {
  Applicant.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      name = json['name'] as String,
      education = json['education'] as String,
      experience = json['experience'] as String,
      registered = json['registered'] as String,
      focus = json['focus'] as String,
      skills = (json['skills'] as List).cast<String>(),
      about = json['about'] as String,
      interview = json['interview'] as String?,
      documents = [
        for (final document in json['documents'] as List)
          ApplicantDocument.fromJson(document as Map<String, dynamic>),
      ],
      // "pending" = baru dijadwalkan interview, belum dinilai
      result = switch (Verdict.values.asNameMap()[json['result']?['status']]) {
        null => null,
        final verdict => (
          verdict: verdict,
          issues: (json['result']['issues'] as List).cast<String>(),
          note: json['result']['note'] as String,
        ),
      };

  final String id;
  final String name;
  final String education;

  /// "Pengalaman 3 tahun"
  final String experience;

  /// "Daftar 3 hari lalu"
  final String registered;
  final String focus;
  final List<String> skills;
  final String about;

  /// "Kamis, 8 Okt · 13:00 (online)"; `null` = belum dijadwalkan.
  final String? interview;
  final List<ApplicantDocument> documents;

  /// `null` = belum ditinjau.
  final Assessment? result;

  int get uploaded => documents.where((document) => document.uploaded).length;
}
