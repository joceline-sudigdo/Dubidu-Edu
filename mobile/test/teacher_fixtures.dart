import 'package:dubidu/models/teacher_home.dart';
import 'package:dubidu/services/session.dart';

import 'engagement_fixtures.dart';
import 'helpers.dart';
import 'parent_fixtures.dart';
import 'payment_fixtures.dart';
import 'social_fixtures.dart';

/// "2026-12-28", [offset] hari dari hari ini.
String dayFromToday(int offset) {
  final DateTime(:year, :month, :day) = todayWib();
  return DateTime.utc(year, month, day + offset).toIso8601String().substring(0, 10);
}

String get scheduleRoute => 'GET /schedule?from=${dayFromToday(-60)}&to=${dayFromToday(60)}';

Map<String, dynamic> sessionJson(
  String id,
  int number,
  int day, {
  String? report,
  String childId = 'c1',
  String kind = 'SESSION',
  String status = 'SCHEDULED',
  bool attention = false,
}) => {
  'kind': kind,
  'id': id,
  'childId': childId,
  'number': number,
  'needsAttention': attention,
  'date': dayFromToday(day),
  'time': '08:00 - 11:00',
  'status': status,
  'reportId': report,
};

Map<String, dynamic> childCardJson(
  String id,
  String initials, {
  int match = 88,
  bool connected = false,
  String? requestId,
}) => {
  'id': id,
  'initials': initials,
  'age': 7,
  'gender': 'MALE',
  'grade': 'SD',
  'city': 'Malang',
  'distanceKm': 4.2,
  'parent': 'Lestari',
  'needs': ['adhd', 'sensory'],
  'needLabels': ['Sulit fokus & konsentrasi'],
  'matchPercent': match,
  'connected': connected,
  'requestId': requestId,
};

Map<String, dynamic> requestJson(String id, String status, {String by = 'PARENT'}) => {
  ...applicationJson(id, status),
  'initiatedBy': by,
  'child': {
    'id': 'k9',
    'name': 'RAP',
    'age': 6,
    'gender': 'MALE',
    'grade': 'TK',
    'condition': 'Speech Delay',
    'needs': [
      {'label': 'Speech delay', 'tone': 'green'},
    ],
  },
};

const _skills = {
  'speech': 60,
  'communication': 70,
  'adhd': 90,
  'sensory': 80,
  'social': 65,
  'autism': 40,
  'academic': 55,
};

/// Teacher yang mendampingi Elisya. Perubahan profil ikut tersimpan di server tiruan.
void serveTeacher(
  FakeServer server, {
  bool verified = true,
  bool empty = false,
  bool plus = false,
  List<Map<String, dynamic>>? sessions,
}) {
  serveRewards(server);
  serveChat(server, threads: [threadJson('chat9', 'Devi Lestari')]);
  final profile = <String, dynamic>{
    'id': 'u1',
    'fullName': 'Nielsen Dave, S.Pd',
    'verified': verified,
    'specialty': 'Spesialis ADHD & Speech Delay',
    'about': 'Sabar dan telaten.',
    'pricePerSession': 150000,
    'availability': 'Senin–Jumat',
    'rating': 4.9,
    'reviewCount': empty ? 0 : 12,
    'specializations': [
      {'label': 'Speech delay', 'tone': 'green'},
    ],
    'skills': _skills,
    'reviews': [
      if (!empty) ...[
        {'name': 'Devi Lestari', 'avatarUrl': null, 'rating': 5, 'quote': 'Sangat sabar.'},
        {'name': 'Rini Hartati', 'avatarUrl': null, 'rating': 4, 'quote': null},
      ],
    ],
  };
  server.replies
    ..['GET /auth/me'] = ((_) => (
      200,
      {
        'user': {...userJson(UserRole.teacher), 'domicile': 'Lowokwaru, Malang'},
        'plan': plus ? {'plan': 'MONTHLY'} : null,
        'stats': {
          'sessionsDone': 14,
          'points': 1250,
          'joined': '2026-01-10T03:00:00.000Z',
          'responseRate': 96,
        },
      },
    ))
    ..['GET /home/teacher'] = ((_) => (
      200,
      {
        'greeting': {'name': 'Nielsen', 'avatarUrl': null},
        'verified': verified,
        'points': 1250,
        'unreadNotifications': 2,
        'children': [if (!empty) childJson('c1', 'Elisya')],
        'todaySchedule': [
          if (!empty) {'sessionId': 's3', 'time': '14:00', 'childName': 'Elisya'},
        ],
        'earnings': {'month': empty ? 0 : 1250000, 'weekGrowthPercent': empty ? 0 : -14},
        'sessions': {'doneThisMonth': empty ? 0 : 6, 'target': 12},
        'checkin': null,
      },
    ))
    ..['GET /teachers/u1'] = ((_) => (200, profile))
    ..['PATCH /teachers/me'] = ((body) {
      final change = {...body as Map<String, dynamic>};
      if (change.remove('headline') case final headline?) profile['specialty'] = headline;
      if (change.remove('specializations') case final List<dynamic> labels) {
        profile['specializations'] = [
          for (final label in labels) {'label': label, 'tone': 'blue'},
        ];
      }
      profile.addAll(change);
      return (200, {'ok': true});
    })
    ..['GET /engagements'] = ((_) => (200, [if (!empty) engagementJson('e1')]))
    ..['GET /engagements/e1'] = ((_) => (200, contractJson('e1')))
    ..['GET /applications'] = ((_) => (
      200,
      [
        if (!empty) ...[
          requestJson('a1', 'PENDING'),
          requestJson('a2', 'PENDING', by: 'TEACHER'),
          applicationJson('a3', 'ACCEPTED'),
          requestJson('a4', 'REJECTED', by: 'TEACHER'),
        ],
      ],
    ))
    ..['GET /applications/a1'] = ((_) => (200, requestJson('a1', 'PENDING')))
    ..['GET /matching/children'] = ((_) => (
      200,
      {
        'skipsLeft': 5,
        'cards': [childCardJson('k1', 'KAS', match: 91), childCardJson('k2', 'BRM', match: 80)],
      },
    ))
    ..[scheduleRoute] = ((_) => (
      200,
      sessions ??
          [
            sessionJson('s1', 1, -3, report: 'r3', attention: true),
            sessionJson('s0', 9, -2, status: 'CANCELLED'),
            sessionJson('s2', 2, -1),
            sessionJson('k1', 0, -1, kind: 'CONSULTATION'),
            sessionJson('s3', 3, 2),
          ],
    ))
    ..['GET /children/c1/reports'] = ((_) => (
      200,
      [
        reportJson('r3', '2026-11-03', number: 7),
        reportJson('r1', '2026-10-20', scores: const [3, 4, 2]),
      ],
    ))
    ..['GET /reports/r3'] = ((_) => (200, reportDetailJson('r3', '2026-11-03')))
    ..['GET /payouts/balance'] = ((_) => (200, balanceJson()))
    ..['GET /payouts'] = ((_) => (200, [payoutJson('PENDING'), payoutJson('REJECTED')]));
}

Map<String, dynamic> balanceJson({int available = 1234567, bool account = true}) => {
  'available': available,
  'held': 300000,
  'heldNote': '1 pembayaran menunggu konfirmasi',
  'minPayout': 50000,
  'payoutFee': 2500,
  'account': account
      ? {'bankName': 'BCA', 'accountNumberMasked': '•••• 4821', 'accountName': 'Nielsen Dave'}
      : null,
};

Map<String, dynamic> payoutJson(String status) => {
  'amount': 500000,
  'fee': 2500,
  'received': 497500,
  'bankName': 'BCA',
  'accountNumberMasked': '•••• 4821',
  'status': status,
  'rejectReason': status == 'REJECTED' ? 'Nama rekening tidak cocok.' : null,
  'date': '12 Des 2026',
};
