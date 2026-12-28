import 'package:dubidu/services/session.dart';

import 'engagement_fixtures.dart';
import 'helpers.dart';
import 'parent_fixtures.dart';
import 'payment_fixtures.dart';

Map<String, dynamic> notificationJson(
  String id, {
  String group = 'today',
  String category = 'booking',
  String? title,
  String? link,
  bool unread = true,
}) => {
  'id': id,
  'group': group,
  'time': '28 mnt lalu',
  'category': category,
  'icon': 'calendar-check',
  'tone': 'blue',
  'title': title ?? 'Kabar $id',
  'body': 'Isi kabar $id',
  'tag': 'Elisya',
  'action': link == null ? null : 'Buka $id',
  'link': link,
  'unread': unread,
};

/// Server mengingat mana yang sudah dibaca.
void serveNotifications(FakeServer server, List<Map<String, dynamic>> items) {
  server.replies['GET /notifications'] = (_) =>
      (200, {'unread': items.where((item) => item['unread'] as bool).length, 'items': items});
  for (final item in items) {
    server.replies['POST /notifications/${item['id']}/read'] = (_) {
      item['unread'] = false;
      return (200, {'ok': true});
    };
  }
  server.replies['POST /notifications/read-all'] = (_) {
    for (final item in items) {
      item['unread'] = false;
    }
    return (200, {'ok': true});
  };
}

const settingsJson = {
  'notifPush': true,
  'notifChat': true,
  'notifReport': true,
  'notifPromo': false,
};

/// Data untuk profil dan pengaturan. Perubahan akun ikut tersimpan di server tiruan.
void serveAccount(FakeServer server, {bool plus = false, bool verified = true}) {
  serveParent(server, full: true, plus: plus);
  serveRewards(server);
  final user = {
    ...userJson(UserRole.parent),
    'email': 'devi@contoh.com',
    'phone': '081234567890',
    'domicile': 'Malang',
    'avatarUrl': null,
    'ktpUrl': verified ? 'https://contoh.com/ktp.jpg' : null,
  };
  Reply save(dynamic change) => (200, {'user': user..addAll((change as Map).cast())});
  server.replies
    ..['GET /auth/me'] = ((_) => (
      200,
      {
        'user': user,
        'plan': plus ? {'plan': 'YEARLY'} : null,
        'stats': {'sessionsDone': 14, 'points': 1250, 'joined': '2026-08-31T18:00:00.000Z'},
      },
    ))
    ..['GET /engagements'] = ((_) => (200, [engagementJson('e1')]))
    ..['PATCH /auth/me'] = save
    ..['POST /auth/change-contact'] = ((body) => body['password'] == 'benar123'
        ? save({
            if ((body['contact'] as String).contains('@'))
              'email': body['contact']
            else
              'phone': body['contact'],
          })
        : (401, {'error': 'Kata sandi salah.'}))
    ..['GET /auth/me/settings'] = ((_) => (200, settingsJson));
}
