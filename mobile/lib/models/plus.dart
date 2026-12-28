enum PlusPeriod {
  monthly('MONTHLY', 'bulanan'),
  yearly('YEARLY', 'tahunan');

  const PlusPeriod(this.code, this.contentKey);

  /// Nama paket di langganan.
  final String code;

  /// Nama paket di daftar harga.
  final String contentKey;
}

class PlusPlan {
  const PlusPlan({
    required this.period,
    required this.title,
    required this.price,
    required this.note,
    this.badge,
  });

  /// `null` untuk paket yang belum dikenal aplikasi ini.
  static PlusPlan? fromJson(Map<String, dynamic> json) {
    final period = PlusPeriod.values
        .where((period) => period.contentKey == json['key'])
        .firstOrNull;
    if (period == null) return null;
    return PlusPlan(
      period: period,
      title: json['title'] as String,
      price: json['price'] as int,
      note: json['note'] as String,
      badge: json['badge'] as String?,
    );
  }

  final PlusPeriod period;
  final String title;
  final int price;
  final String note;
  final String? badge;
}

/// Halaman Dubidu Plus: harga dan langganan yang sedang berjalan.
class PlusOffer {
  const PlusOffer({required this.plans, required this.current, required this.until});

  final List<PlusPlan> plans;

  /// `null` = paket Gratis.
  final PlusPeriod? current;

  /// Akhir masa langganan, misalnya "28 Jan 2027".
  final String? until;
}
