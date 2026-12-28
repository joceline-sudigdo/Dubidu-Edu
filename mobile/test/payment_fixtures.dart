import 'helpers.dart';

Map<String, dynamic> paymentJson({String status = 'PENDING', String? rejectReason}) => {
  'id': 'p1',
  'invoiceNo': 'DUB-ABC123',
  'purpose': 'SUBSCRIPTION',
  'amount': 590000,
  'amountDue': 590123,
  'uniqueCode': 123,
  'status': status,
  'rejectReason': rejectReason,
};

/// QRIS dengan nominal Rp590.123.
const qrisText =
    '00020101021226670016COM.NOBUBANK.WWW01189360050300000879140214123456789012340303UMI'
    '5204541153033605406590123' // nominal di tag 54
    '5802ID5906DUBIDU6006MALANG61056514162070703A0163041234';

Map<String, dynamic> checkoutJson({DateTime? expiresAt}) => {
  'mode': 'manual',
  'paymentId': 'p1',
  'invoiceNo': 'DUB-ABC123',
  'amount': 590000,
  'uniqueCode': 123,
  'amountDue': 590123,
  'expiresAt': (expiresAt ?? DateTime.now().add(const Duration(minutes: 59, seconds: 58)))
      .toUtc()
      .toIso8601String(),
  'methods': [
    {
      'id': 'm1',
      'type': 'QRIS',
      'label': 'QRIS GoPay DUBIDU',
      'bankName': null,
      'accountNumber': null,
      'accountName': 'DUBIDU',
      'qrImageUrl': null,
      'qrString': qrisText,
      'instructions': null,
    },
    {
      'id': 'm2',
      'type': 'BANK_TRANSFER',
      'label': 'Transfer BCA',
      'bankName': 'BCA',
      'accountNumber': '0123456789',
      'accountName': 'Dubidu Indonesia',
      'qrImageUrl': null,
      'qrString': null,
      'instructions': 'Tulis nomor invoice di berita transfer.',
    },
  ],
  'steps': <String>[],
};

/// Tagihan `p1`. Statusnya [status], atau `VERIFYING` setelah bukti dikirim.
void servePayment(
  FakeServer server, {
  String status = 'PENDING',
  String? rejectReason,
  DateTime? expiresAt,
}) {
  var current = status;
  server.replies
    ..['GET /payments/p1'] = ((_) =>
        (200, paymentJson(status: current, rejectReason: rejectReason)))
    ..['POST /payments/p1/checkout'] = ((_) => (200, checkoutJson(expiresAt: expiresAt)))
    ..['POST /uploads?folder=bukti-bayar'] = ((_) => (200, {'url': 'https://file.test/bukti.png'}))
    ..['POST /payments/p1/proof'] = (_) {
      current = 'VERIFYING';
      return (200, paymentJson(status: current));
    };
}

void servePlus(FakeServer server, {String? plan}) => server.replies
  ..['GET /subscription'] = ((_) => (
    200,
    {
      'active': plan != null,
      'plan': plan,
      'until': plan == null ? null : '28 Jan 2027',
      'consultationsUsed': 0,
      'prices': {'MONTHLY': 59000, 'YEARLY': 590000},
    },
  ))
  ..['GET /content/plans'] = ((_) => (
    200,
    {
      'key': 'plans',
      'value': [
        for (final (role, monthly) in const [('parent', 59000), ('teacher', 49000)]) ...[
          {
            'role': role,
            'key': 'bulanan',
            'title': 'Bulanan',
            'price': monthly,
            'note': 'per bulan',
            'badge': null,
          },
          {
            'role': role,
            'key': 'tahunan',
            'title': 'Tahunan',
            'price': monthly * 10,
            'note': 'per tahun · setara Rp49.100/bln',
            'badge': 'Hemat 17%',
          },
        ],
      ],
    },
  ));

Map<String, dynamic> voucherJson(String id, {String status = 'ACTIVE', bool expired = false}) => {
  'id': id,
  'rewardId': 'r-kopi',
  'rewardTitle': 'Voucher Kopi Rp25rb',
  'code': 'DBD-KOPI-$id',
  'cost': 300,
  'status': status,
  'expiresAt': expired ? '2026-01-01T00:00:00.000Z' : '2099-01-01T00:00:00.000Z',
  'redeemedLabel': '1 Des 2026',
  'expiresLabel': '31 Des 2026',
};

/// Doobie Rewards yang saldonya berubah setelah klaim dan penukaran.
void serveRewards(
  FakeServer server, {
  int points = 1250,
  int collected = 1250,
  List<Map<String, dynamic>> vouchers = const [],
}) {
  var balance = points;
  var total = collected;
  final owned = [...vouchers];
  final claimed = <String>[];
  Map<String, dynamic> reward(
    String id,
    String title,
    int cost,
    String category,
    String icon, {
    int? minLevel,
  }) => {
    'id': id,
    'role': 'parent',
    'title': title,
    'subtitle': 'Keterangan $title',
    'cost': cost,
    'category': category,
    'icon': icon,
    'minLevel': minLevel,
    'stock': null,
  };
  Map<String, dynamic> mission(String id, String title, int reward, String action) => {
    'id': id,
    'title': title,
    'subtitle': 'Keterangan misi',
    'reward': reward,
    'actionLabel': action,
  };
  Map<String, dynamic> level(int level, String name, int min, [String? perk]) => {
    'level': level,
    'name': name,
    'min': min,
    'perk': perk,
  };
  server.replies
    ..['GET /rewards'] = ((_) => (
      200,
      {
        'points': balance,
        'lifetimePoints': total,
        'levels': [
          level(1, 'Tunas', 0),
          level(2, 'Mekar', 300),
          level(3, 'Bersinar', 800),
          level(4, 'Bintang', 2000, 'Cashback 15%'),
          level(5, 'Legenda', 4000, 'Psikolog gratis'),
        ],
        'rewards': [
          reward('r-kopi', 'Voucher Kopi Rp25rb', 300, 'Voucher', 'coffee'),
          reward('r-belanja', 'Voucher Belanja Rp50rb', 1600, 'Voucher', 'shopping-bag'),
          reward('r-cashback', 'Cashback Sesi 10%', 400, 'Cashback', 'percent'),
          reward('r-terapi', 'Diskon Terapi 20%', 500, 'Kesehatan', 'activity'),
          reward('r-psikolog', 'Psikolog GRATIS', 2500, 'Kesehatan', 'heart', minLevel: 5),
        ],
        'missions': [
          mission('m-report', 'Isi laporan perkembangan', 30, 'Klaim'),
          mission('m-review', 'Beri ulasan teacher', 50, 'Kerjakan'),
          mission('m-webinar', 'Ikut kelas komunitas', 40, 'Daftar'),
          mission('m-invite', 'Ajak teman bergabung', 200, 'Bagikan'),
        ],
        'claimedMissions': claimed,
      },
    ))
    ..['GET /rewards/redemptions'] = ((_) => (200, owned))
    ..['POST /missions/m-report/claim'] = (_) {
      claimed.add('m-report');
      balance += 30;
      total += 30;
      return (
        200,
        {
          'mission': {'id': 'm-report', 'title': 'Isi laporan perkembangan', 'reward': 30},
          'points': balance,
        },
      );
    }
    ..['POST /rewards/r-kopi/redeem'] = (_) {
      balance -= 300;
      owned.insert(0, voucherJson('9'));
      return (
        201,
        {
          'redemption': {'code': 'DBD-KOPI-9'},
          'points': balance,
        },
      );
    };
}

/// Riwayat transaksi: dua pembayaran dan satu pendapatan.
void serveTransactions(FakeServer server) => server.replies['GET /payments/history'] = (_) => (
  200,
  [
    {
      'id': 'p2',
      'title': 'Dubidu Plus',
      'subtitle': 'Paket tahunan',
      'amount': -590123,
      'method': 'Menunggu pembayaran',
      'status': 'Diproses',
      'date': '28 Des 2026',
    },
    {
      'id': 'p1',
      'title': 'Konsultasi Psikolog',
      'subtitle': 'Amanda Putri, M.Psi · untuk Elisya',
      'amount': -150000,
      'method': 'QRIS GoPay DUBIDU',
      'status': 'Berhasil',
      'date': '20 Des 2026',
    },
    {
      'id': 'in-p3',
      'title': 'Honor konsultasi',
      'subtitle': 'Amanda Putri · dari Devi',
      'amount': 90000,
      'method': 'Saldo Dubidu',
      'status': 'Berhasil',
      'date': '19 Des 2026',
    },
  ],
);
