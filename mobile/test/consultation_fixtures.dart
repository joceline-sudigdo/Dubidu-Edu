import 'helpers.dart';

Map<String, dynamic> psychologistJson(
  String id,
  String name, {
  double rating = 4.9,
  int price = 200000,
  int discount = 0,
  String? badge,
  List<String> categories = const ['ADHD'],
}) => {
  'id': id,
  'userId': 'u-$id',
  'name': name,
  'avatarUrl': null,
  'title': 'Psikolog Klinis Anak',
  'badge': badge,
  'rating': rating,
  'reviews': 48,
  'experience': '8 tahun pengalaman',
  'place': 'Online & Malang',
  'tags': [...categories, 'Regulasi Emosi', 'Parenting'],
  'categories': categories,
  'basePrice': price,
  'discountPercent': discount,
  'finalPrice': price * (100 - discount) ~/ 100,
  'duration': 60,
};

final psychologistsJson = [
  psychologistJson('p1', 'Amanda Putri, M.Psi', badge: 'Top Rated', rating: 4.9),
  psychologistJson('p2', 'Bagus Pratama, M.Psi', rating: 4.6, price: 180000, discount: 10),
  psychologistJson('p3', 'Citra Dewi, M.Psi', rating: 4.8, price: 250000, categories: ['Autisme']),
];

Map<String, dynamic> _day(String date, String day, String status, List<String> slots) => {
  'id': date,
  'date': date,
  'day': day,
  'dayOfMonth': int.parse(date.substring(8)),
  'status': status,
  'times': [
    for (final slot in slots)
      {
        'slotId': '$date ${slot.substring(0, 5)}',
        'time': slot.substring(0, 5),
        'status': slot.substring(6),
      },
  ],
};

/// Psikolog, jadwal seminggu, dan pemesanan. Jam yang dipesan langsung penuh.
void serveConsultations(FakeServer server, {int percent = 0}) {
  final booked = <String>{};
  server.replies['GET /psychologists'] = (_) => (200, psychologistsJson);
  for (final psychologist in psychologistsJson) {
    server.replies
      ..['GET /psychologists/${psychologist['id']}'] = ((_) => (200, psychologist))
      ..['GET /psychologists/${psychologist['id']}/availability'] = (_) {
        final days = [
          _day('2026-12-29', 'Sel', 'full', ['09:00 full', '10:00 full']),
          _day('2026-12-30', 'Rab', 'open', [
            '09:00 full',
            '10:00 open',
            '13:00 open',
            '15:00 open',
          ]),
          _day('2027-01-02', 'Sab', 'few', ['09:00 last']),
        ];
        for (final day in days) {
          for (final slot in day['times'] as List) {
            if (booked.contains(slot['slotId'])) slot['status'] = 'full';
          }
        }
        return (200, days);
      };
  }
  server.replies
    ..['POST /consultations/quote'] = (body) {
      final base =
          psychologistsJson.firstWhere((item) => item['id'] == body['psychologistId'])['basePrice']
              as int;
      final discount = base * percent ~/ 100;
      return (
        200,
        {
          'basePrice': base,
          'discount': discount,
          'finalPrice': base - discount,
          'percent': percent,
          'promoCode': null,
        },
      );
    }
    ..['POST /consultations'] = (body) {
      if (!booked.add(body['slotId'] as String)) {
        return (409, {'error': 'Jadwal ini baru saja dipesan orang lain.'});
      }
      return (
        201,
        {
          'consultation': {'id': 'k9'},
          'payment': {'id': 'p1'},
        },
      );
    };
}

Map<String, dynamic> consultationJson(
  String id, {
  String? observation = 'Fokus Elisya membaik saat ada jadwal bergambar.',
  String recommendation = 'Lanjutkan shadow teacher, Terapi wicara, Kurangi gula',
  String? followUp = 'Evaluasi lagi bulan depan',
}) => {
  'id': id,
  'status': 'COMPLETED',
  'type': 'VIDEO',
  'date': '12 Des 2026',
  'time': '09:00',
  'durationMin': 60,
  'psychologist': {
    'id': 'p1',
    'name': 'Amanda Putri, M.Psi',
    'title': 'Psikolog Klinis Anak',
    'avatarUrl': null,
  },
  'child': {'id': 'c1', 'name': 'Elisya'},
  'complaint': 'Sering tantrum saat bel berbunyi',
  'result': observation == null
      ? null
      : {'observation': observation, 'recommendation': recommendation, 'followUp': followUp},
};

void serveObservations(FakeServer server, List<Map<String, dynamic>> rows) {
  server.replies['GET /consultations?status=COMPLETED'] = (_) => (200, rows);
  for (final row in rows) {
    server.replies['GET /consultations/${row['id']}'] = (_) => (200, row);
  }
}
