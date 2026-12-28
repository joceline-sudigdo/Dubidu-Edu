import 'helpers.dart';

Map<String, dynamic> childJson(String id, String name, {String gender = 'FEMALE'}) => {
  'id': id,
  'name': name,
  'fullName': '$name Putri',
  'grade': 'SD',
  'condition': 'ADHD & Regulasi Sensori',
  'city': 'Malang',
  'gender': gender,
  'skills': ['adhd', 'sensory'],
};

Map<String, dynamic> cardJson(String id, String name, {int match = 90, bool connected = false}) => {
  'id': id,
  'name': name,
  'avatarUrl': null,
  'about': 'Sabar dan telaten.',
  'city': 'Malang',
  'price': 150000,
  'rating': 4.8000000001,
  'reviews': 28,
  'experience': 4,
  'sessions': 210,
  'responseRate': 96,
  'skills': _skills,
  'matchPercent': match,
  'reasons': ['Kuat di ADHD & Fokus (94), sesuai kebutuhan Elisya', 'Berdomisili di Malang'],
  'caution': 'Belum pernah mendampingi anak TK.',
  'connected': connected,
};

Map<String, dynamic> profileJson(String id, String name) => {
  'id': id,
  'fullName': name,
  'about': 'Sabar dan telaten.',
  'area': 'Lowokwaru, Malang',
  'pricePerSession': 150000,
  'rating': 4.9,
  'reviewCount': 1,
  'experienceYears': 4,
  'sessionsDone': 210,
  'avatarUrl': null,
  'skills': _skills,
  'reviews': [
    {
      'id': 'r1',
      'name': 'Rini Hartati',
      'avatarUrl': null,
      'rating': 5,
      'quote': 'Sangat membantu.',
    },
  ],
};

const _skills = {
  'speech': 60,
  'communication': 70,
  'adhd': 94,
  'sensory': 82,
  'social': 72,
  'autism': 60,
  'academic': 80,
};

Map<String, dynamic> _checkin({required bool done}) => {
  'todayDone': done,
  'days': [
    for (final (i, day) in const ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'].indexed)
      {
        'day': day,
        'reward': const [10, 15, 20, 25, 30, 40, 100][i],
        'status': 'upcoming',
      },
  ],
};

/// Balasan server untuk beranda dan pencarian teacher.
void serveParent(
  FakeServer server, {
  List<Map<String, dynamic>>? children,
  bool plus = false,
  bool question = false,
  bool full = false,
  int? skipsLeft = 5,
}) {
  final kids = children ?? [childJson('c1', 'Elisya')];
  server.replies
    ..['GET /auth/me'] = ((_) => (
      200,
      {
        'user': <String, dynamic>{},
        'plan': plus ? {'id': 'p1'} : null,
      },
    ))
    ..['GET /home/parent'] = ((_) => (
      200,
      {
        'greeting': {'name': 'Mama Devi', 'avatarUrl': null},
        'points': 1250,
        'unreadNotifications': full ? 2 : 0,
        'children': kids,
        'quickQuestion': question
            ? {
                'id': 'q1',
                'from': 'Nielsen Dave',
                'fromAvatarUrl': null,
                'text': 'Boleh ajak Elisya ke taman hari ini?',
              }
            : null,
        'activeTeachers': [
          if (full)
            {
              'engagementId': 'e1',
              'teacherId': 't9',
              'name': 'Nielsen',
              'avatarUrl': null,
              'next': 'Sen, 09.00',
            },
        ],
        'checkin': kids.isEmpty ? null : _checkin(done: false),
      },
    ))
    ..['GET /engagements?status=ACTIVE'] = ((_) => (
      200,
      [
        if (full) {'id': 'e1', 'chatId': 'chat9'},
      ],
    ))
    ..['GET /consultations?status=COMPLETED'] = ((_) => (
      200,
      [
        if (full)
          {
            'id': 'k1',
            'psychologist': {'name': 'Amanda Putri, M.Psi'},
            'child': {'name': 'Elisya'},
            'result': {'observation': 'Fokus membaik.'},
          },
      ],
    ))
    ..['GET /favorites'] = ((_) => (200, {'teachers': <String>[], 'psychologists': <String>[]}));
  for (final kid in kids) {
    server.replies['GET /matching/teachers?childId=${kid['id']}'] = (_) => (
      200,
      {
        'skipsLeft': skipsLeft,
        'cards': [
          cardJson('t1', 'Sarah Aulia, S.Psi', match: 95),
          cardJson('t2', 'Rina Kartika, S.Pd', match: 91),
          cardJson('t3', 'Teguh Wibisono, S.Pd', match: 80),
        ],
      },
    );
  }
}
