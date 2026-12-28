import 'helpers.dart';
import 'parent_fixtures.dart';

Map<String, dynamic> engagementJson(
  String id, {
  String teacherId = 't9',
  String teacher = 'Nielsen Dave, S.Pd',
  String status = 'ACTIVE',
  int done = 6,
  int total = 9,
  String? nextSession = 'Jumat, 15:00',
}) => {
  'id': id,
  'status': status,
  'teacher': {'id': teacherId, 'name': teacher, 'avatarUrl': null},
  'parent': {'id': 'u1', 'name': 'Devi Lestari', 'avatarUrl': null},
  'child': {'id': 'c1', 'name': 'Elisya', 'fullName': 'Elisya Putri', 'age': 7, 'gender': 'FEMALE'},
  'chatId': 'chat9',
  'tags': [
    {'label': 'Speech Delay', 'tone': 'green'},
    {'label': 'Regulasi Emosi & Sensori', 'tone': 'blue'},
  ],
  'nextSession': nextSession,
  'done': done,
  'total': total,
  'phase': 'Tahap Adaptasi',
  'ratePerSession': 150000,
  'frequency': '2x seminggu',
  'location': 'Rumah anak, Malang',
  'startDate': '2026-10-05',
  'endDate': null,
};

/// Rincian kontrak; jadwalnya Selasa dan Jumat pukul 08.00–11.00 WIB.
Map<String, dynamic> contractJson(String id, {int done = 6, int total = 9}) => {
  ...engagementJson(id, done: done, total: total),
  'sessions': [
    for (final (number, start, status) in const [
      (1, '2026-10-06T01:00:00.000Z', 'COMPLETED'),
      (2, '2026-10-09T01:00:00.000Z', 'CANCELLED'),
      (4, '2099-01-09T01:00:00.000Z', 'SCHEDULED'),
      (3, '2099-01-06T01:00:00.000Z', 'SCHEDULED'),
    ])
      {
        'id': 's$number',
        'number': number,
        'startAt': start,
        'endAt': start.replaceFirst('T01', 'T04'),
        'location': 'Rumah anak',
        'status': status,
      },
  ],
};

Map<String, dynamic> applicationJson(String id, String status, {String teacher = 'Sarah Putri'}) =>
    {
      'id': id,
      'status': status,
      'initiatedBy': 'PARENT',
      'date': '12 Sep 2026',
      'child': {'id': 'c1', 'name': 'Elisya'},
      'teacher': {
        'id': 't-$id',
        'name': '$teacher, S.Pd',
        'avatarUrl': null,
        'specialty': 'Autism Spectrum',
        'verified': true,
      },
    };

Map<String, dynamic> reportJson(
  String id,
  String date, {
  int number = 5,
  List<num> scores = const [4, 3.5, 5],
  String? achievement = 'Fokus 20 menit tanpa jeda.',
  bool attention = false,
}) => {
  'id': id,
  'sessionId': 's-$id',
  'date': date,
  'number': number,
  'teacher': 'Nielsen Dave, S.Pd',
  'time': '08:00 - 11:00',
  'scores': [
    for (final (i, label) in const ['Fokus', 'Sosial', 'Sensori'].indexed)
      {'label': label, 'value': scores[i], 'status': 'Baik', 'tone': 'green'},
  ],
  'dailyNote': 'Elisya mengikuti kegiatan dengan tenang.',
  'achievement': achievement,
  'sensoryNote': null,
  'needsAttention': attention,
};

Map<String, dynamic> reportDetailJson(
  String id,
  String date, {
  bool full = true,
  List<num> scores = const [4, 3.5, 5],
}) => {
  ...reportJson(id, date, scores: scores, achievement: full ? 'Fokus 20 menit tanpa jeda.' : null),
  'childName': 'Elisya',
  'verifiedAt': '2026-11-03T05:30:00.000Z',
  'teacherNote': full ? ['Hari ini **fokus Elisya** membaik.', 'Terima kasih, Bunda!'] : <String>[],
  'improved': full
      ? ['Kontak mata', 'Menunggu giliran saat bermain bersama teman sekelas']
      : <String>[],
  'attention': full ? ['Suara keras'] : <String>[],
  'homeTip': full ? 'Siapkan headphone saat ramai.' : null,
  'aspects': [
    {'label': 'Fokus', 'value': 4, 'trend': 'Naik', 'delta': '+0.5', 'tone': 'green'},
    {'label': 'Regulasi Emosi', 'value': 3.5, 'trend': 'Stabil', 'delta': '', 'tone': 'blue'},
    {'label': 'Musik', 'value': 2, 'trend': 'Perlu Perhatian', 'delta': '-0.5', 'tone': 'red'},
  ],
  'growthScore': 4.2,
  'growthDelta': full ? '+12%' : '',
  'photos': full
      ? [
          {'url': 'https://example.test/1.jpg', 'caption': 'Menyusun balok'},
          {'url': 'https://example.test/2.jpg', 'caption': null},
        ]
      : <Object>[],
};

/// Orang tua dengan satu kontrak aktif dan tiga laporan.
void serveEngagements(FakeServer server) {
  serveParent(server, children: [childJson('c1', 'Elisya'), childJson('c2', 'Kiyoko')], full: true);
  server.replies
    ..['GET /engagements'] = ((_) => (
      200,
      [
        engagementJson('e1'),
        engagementJson('e0', teacherId: 't8', teacher: 'Sarah Aulia, S.Psi', status: 'COMPLETED'),
      ],
    ))
    ..['GET /engagements/e1'] = ((_) => (200, contractJson('e1')))
    ..['GET /applications'] = ((_) => (
      200,
      [
        applicationJson('a1', 'ACCEPTED'),
        applicationJson('a2', 'PENDING', teacher: 'Kevin Aditya'),
        applicationJson('a3', 'REJECTED', teacher: 'Citra Sari'),
      ],
    ))
    ..['GET /children/c1/reports'] = ((_) => (
      200,
      [
        reportJson('r3', '2026-11-03', number: 7),
        reportJson('r2', '2026-10-27', number: 6, scores: const [3, 3, 3], attention: true),
        reportJson('r1', '2026-10-20', scores: const [3, 4, 2], achievement: null),
      ],
    ))
    ..['GET /children/c2/reports'] = ((_) => (200, <Object>[]))
    ..['GET /reports/r3'] = ((_) => (200, reportDetailJson('r3', '2026-11-03')));
}
