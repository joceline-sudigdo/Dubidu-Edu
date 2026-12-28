import 'helpers.dart';
import 'teacher_fixtures.dart';

/// Senin, 28 Des 2026 pukul 10:00 WIB.
final psychologistNow = DateTime.utc(2026, 12, 28, 3);

Map<String, dynamic> sessionJson(
  String id,
  String start, {
  String status = 'CONFIRMED',
  String type = 'VIDEO',
  String parent = 'Devi Lestari',
  String parentId = 'partner-d1',
  String? child = 'Elisya',
  String? complaint = 'Sering tantrum saat bel berbunyi',
  Map<String, dynamic>? result,
}) => {
  'id': id,
  'status': status,
  'type': type,
  'scheduledAt': start,
  'date': '',
  'time': '',
  'durationMin': 60,
  'psychologist': {
    'id': 'p1',
    'name': 'Amanda Putri, M.Psi',
    'title': 'Psikolog Klinis Anak',
    'avatarUrl': null,
  },
  'parent': {'id': parentId, 'name': parent},
  'child': child == null ? null : {'id': 'c1', 'name': child, 'gender': 'FEMALE'},
  'complaint': complaint,
  'result': result,
};

Map<String, dynamic> applicantJson(
  String id,
  String name, {
  Map<String, dynamic>? result,
  String? interview,
}) => {
  'id': id,
  'name': name,
  'education': 'S1 PG PAUD',
  'experience': 'Pengalaman 3 tahun',
  'registered': 'Daftar kemarin',
  'focus': 'ADHD & Speech Delay',
  'skills': ['ADHD', 'Speech Delay'],
  'about': 'Terbiasa mendampingi anak usia dini di kelas inklusi.',
  'interview': interview,
  'documents': [
    {'label': 'KTP', 'uploaded': true, 'url': 'https://files.test/ktp.pdf'},
    {'label': 'Ijazah', 'uploaded': true, 'url': 'https://files.test/ijazah.png'},
    {'label': 'Sertifikat pelatihan', 'uploaded': false, 'url': null},
    {'label': 'CV / Portofolio', 'uploaded': true, 'url': 'https://files.test/cv.pdf'},
  ],
  'result': ?result,
};

/// Akun psikolog dengan empat sesi, tiga pendaftar, dan jam praktik besok.
void servePsychologist(FakeServer server) {
  const profile = 'p1';
  final me = <String, dynamic>{
    'id': profile,
    'about': 'Mendampingi keluarga sejak 2018.',
    'title': 'Psikolog Klinis Anak',
    'place': 'Online & Malang',
    'experienceYears': 8,
    'rating': 4.9,
    'reviewCount': 48,
    'categories': ['ADHD'],
    'tags': ['ADHD', 'Regulasi Emosi'],
    'basePrice': 200000,
    'discountPercent': 0,
    'durationMinutes': 60,
  };
  final sessions = [
    sessionJson('k3', '2026-12-30T06:00:00.000Z', parent: 'Rina Wijaya', parentId: 'u-rina'),
    sessionJson('k2', '2026-12-28T06:00:00.000Z', type: 'CHAT', child: null, complaint: null),
    sessionJson('k1', '2026-12-28T03:10:00.000Z'),
    sessionJson('k9', '2026-12-29T03:00:00.000Z', status: 'PENDING_PAYMENT', parent: 'Belum Bayar'),
    sessionJson(
      'k0',
      '2026-12-12T02:00:00.000Z',
      status: 'COMPLETED',
      result: {
        'observation': 'Fokus membaik dengan jadwal bergambar.',
        'recommendation': 'Terapi wicara, Asesmen lanjutan',
        'followUp': null,
      },
    ),
  ];
  final applicants = [
    applicantJson('a1', 'Sari Indah'),
    applicantJson(
      'a2',
      'Bima Saputra',
      interview: 'Kamis, 31 Des · 13:00 (online)',
      result: {'status': 'pending', 'issues': <String>[], 'note': ''},
    ),
    applicantJson(
      'a3',
      'Tono Hadi',
      result: {
        'status': 'revision',
        'issues': ['Sertifikat pelatihan belum diunggah'],
        'note': 'Lengkapi dulu ya.',
      },
    ),
  ];
  final slots = [
    {'slotId': 's9', 'time': '09:00', 'status': 'open'},
    {'slotId': 's10', 'time': '10:00', 'status': 'full'},
  ];

  server.replies
    ..['GET /auth/me'] = ((_) => (
      200,
      {
        'user': {
          'id': 'u1',
          'role': 'PSYCHOLOGIST',
          'fullName': 'Amanda Putri, M.Psi',
          'nickname': 'Amanda',
        },
        'psychologistProfile': me,
      },
    ))
    ..['PATCH /psychologists/me'] = (body) {
      me.addAll((body as Map).cast<String, dynamic>());
      return (200, me);
    }
    ..['GET /notifications'] = ((_) => (200, {'items': <Object>[], 'unread': 2}))
    ..['GET /payouts/balance'] = ((_) => (200, {...balanceJson(), 'totalEarned': 12500000}))
    ..['GET /consultations'] = ((_) => (200, sessions))
    ..['GET /consultations/k1/join'] = ((_) =>
        (200, {'url': 'https://meet.test/k1', 'provider': 'daily', 'type': 'VIDEO'}))
    ..['GET /consultations/k3/join'] = ((_) =>
        (425, {'error': 'Ruang konsultasi dibuka pukul 12:45 WIB.'}))
    ..['GET /children/c1'] = ((_) => (
      200,
      {
        'age': 7,
        'needs': [
          {'label': 'ADHD'},
          {'label': 'Regulasi Sensori'},
        ],
      },
    ))
    ..['GET /psychologists/me/teacher-applicants'] = ((_) => (200, applicants))
    ..['GET /psychologists/p1/availability?days=15'] = ((_) => (
      200,
      [
        {
          'id': '2026-12-29',
          'date': '2026-12-29',
          'day': 'Sel',
          'dayOfMonth': 29,
          'status': 'open',
          'times': slots,
        },
      ],
    ))
    ..['POST /psychologists/me/slots'] = (body) {
      final starts = (body['startAts'] as List).cast<String>();
      for (final start in starts) {
        slots.add({'slotId': start, 'time': start.substring(11, 16), 'status': 'open'});
      }
      return (201, {'created': starts.length});
    }
    ..['DELETE /psychologists/me/slots/s9'] = (_) {
      slots.removeWhere((slot) => slot['slotId'] == 's9');
      return (200, null);
    };
  for (final session in sessions) {
    server.replies['PATCH /consultations/${session['id']}/result'] = (body) {
      session
        ..['status'] = 'COMPLETED'
        ..['result'] = {...body as Map, 'followUp': null};
      return (200, session);
    };
  }
  for (final applicant in applicants) {
    server.replies['PUT /psychologists/me/teacher-applicants/${applicant['id']}'] = (body) {
      if (body['interview'] case final interview?) {
        applicant['interview'] = interview;
        applicant['result'] ??= {'status': 'pending', 'issues': <String>[], 'note': ''};
      } else {
        applicant['result'] = body;
      }
      return (200, body);
    };
  }
}
