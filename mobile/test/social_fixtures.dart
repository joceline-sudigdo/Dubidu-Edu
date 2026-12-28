import 'helpers.dart';

Map<String, dynamic> threadJson(
  String id,
  String name, {
  int unread = 0,
  String preview = 'Halo!',
  String type = 'TEACHER',
}) => {
  'id': id,
  'type': type,
  'partner': {
    'id': 'partner-$id',
    'name': name,
    'role': type == 'TEACHER' ? 'Shadow Teacher' : 'Psikolog Anak',
    'avatarUrl': null,
    'verified': true,
  },
  'child': 'Elisya',
  'preview': preview,
  'time': '09:42',
  'unread': unread,
  'muted': false,
};

Map<String, dynamic> messageJson(
  String id, {
  bool mine = false,
  String? text,
  Map<String, String>? schedule,
  String? uri,
  DateTime? at,
}) => {
  'id': id,
  'from': mine ? 'me' : 'them',
  'type': schedule != null
      ? 'schedule'
      : uri != null
      ? 'image'
      : 'text',
  'text': text,
  'uri': uri,
  ...?schedule,
  'time': '09:42',
  'createdAt': (at ?? DateTime.now()).toUtc().toIso8601String(),
};

const offerJson = {
  'title': 'Sesi Uji Coba (Trial)',
  'date': 'Selasa, 5 Januari 2027',
  'hours': '08:00 - 11:00 WIB',
  'place': 'Rumah anak',
};

Map<String, dynamic> postJson(
  String id, {
  String author = 'Sarah',
  String role = 'Orang Tua',
  String topic = 'ADHD',
  String? text,
  bool mine = false,
  bool liked = false,
  List<String> photos = const [],
}) => {
  'id': id,
  'author': author,
  'authorRole': role,
  'authorAvatarUrl': null,
  'isMine': mine,
  'time': 'Diposting 3 menit lalu',
  'text': text ?? 'Cerita $id',
  'photos': photos,
  'likeCount': 12,
  'likedByMe': liked,
  'commentCount': 2,
  'topic': topic,
};

Map<String, dynamic> commentJson(String id, String text, {bool mine = false}) => {
  'id': id,
  'author': mine ? 'Devi' : 'Ayas',
  'authorRole': mine ? 'Orang Tua' : 'Shadow Teacher',
  'authorAvatarUrl': null,
  'isMine': mine,
  'text': text,
  'time': 'Diposting baru saja',
};

void serveChat(
  FakeServer server, {
  List<Map<String, dynamic>>? threads,
  List<Map<String, dynamic>> messages = const [],
}) {
  final rows = threads ?? [threadJson('c1', 'Nielsen Dave, S.Pd')];
  server.replies['GET /conversations'] = (_) => (200, rows);
  for (final thread in rows) {
    final id = thread['id'];
    server.replies
      ..['GET /conversations/$id/messages'] = ((_) => (200, messages))
      ..['POST /conversations/$id/read'] = ((_) => (200, {'ok': true}));
    if (messages.isNotEmpty) {
      server.replies['GET ${pollRoute('$id', messages.last)}'] = (_) => (200, []);
    }
  }
}

String pollRoute(String id, Map<String, dynamic> last) =>
    '/conversations/$id/messages?after=${Uri.encodeQueryComponent(last['createdAt'] as String)}';

void servePosts(FakeServer server, List<Map<String, dynamic>> posts, {String? next}) {
  server.replies['GET /posts'] = (_) => (200, {'posts': posts, 'nextCursor': next});
}
