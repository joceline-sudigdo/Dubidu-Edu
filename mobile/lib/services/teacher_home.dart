import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/child.dart';
import '../models/parent_home.dart';
import '../models/teacher_home.dart';
import 'api_client.dart';
import 'api_errors.dart';
import 'chat.dart';
import 'engagements.dart';
import 'fish_log.dart';
import 'reports.dart';
import 'session.dart';

/// Data akun shadow teacher yang sedang masuk. Dimuat ulang saat akunnya berganti.
final teacherHomeProvider = AsyncNotifierProvider<TeacherHomeNotifier, TeacherHome>(
  TeacherHomeNotifier.new,
  retry: (_, _) => null, // klien API sudah mengulang sendiri
);

class TeacherHomeNotifier extends AsyncNotifier<TeacherHome> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<TeacherHome> build() async {
    final session = ref.watch(sessionProvider.select((s) => (id: s?.id, role: s?.role)));
    if (session.role != UserRole.teacher) {
      throw const ApiException(403, 'Halaman ini hanya untuk akun shadow teacher.');
    }
    final [me, home] = await Future.wait<dynamic>([
      _api.get('/auth/me'),
      _api.get('/home/teacher'),
    ]);
    final checkin = home['checkin'];
    return TeacherHome(
      name: home['greeting']['name'] as String,
      verified: home['verified'] as bool,
      points: home['points'] as int,
      unread: home['unreadNotifications'] as int,
      plus: me['plan'] != null,
      children: [for (final child in home['children'] as List) Child.fromJson(child)],
      today: [
        for (final session in home['todaySchedule'] as List)
          (time: session['time'] as String, childName: session['childName'] as String),
      ],
      earnings: home['earnings']['month'] as int,
      growthPercent: home['earnings']['weekGrowthPercent'] as int,
      done: home['sessions']['doneThisMonth'] as int,
      target: home['sessions']['target'] as int,
      checkin: checkin == null ? CheckinWeek.empty() : CheckinWeek.fromJson(checkin),
    );
  }

  /// Klaim ikan hari ini untuk anak pertama. Mengembalikan jumlah yang didapat.
  Future<int> claimCheckin() async {
    final data = await _api.post('/checkins', {
      'childId': state.requireValue.children.first.id,
      'mood': 'SENANG',
    });
    _update(
      (home) => home.copyWith(
        points: data['points'] as int,
        checkin: CheckinWeek(days: home.checkin.days, claimed: true),
      ),
    );
    final earned = data['pointsEarned'] as int;
    ref.read(fishLogProvider.notifier).add('Check-in harian', earned);
    return earned;
  }

  void setPoints(int points) => _update((home) => home.copyWith(points: points));

  void setUnread(int unread) => _update((home) => home.copyWith(unread: unread));

  void _update(TeacherHome Function(TeacherHome home) change) {
    if (state.value case final home?) state = AsyncData(change(home));
  }
}

/// Jadwal pendampingan dua bulan ke belakang dan ke depan, terlama lebih dulu.
final teacherSessionsProvider = FutureProvider.autoDispose<List<TeacherSession>>(
  retry: (_, _) => null,
  (ref) async {
    ref.watch(sessionProvider.select((session) => session?.id));
    final today = todayWib();
    String day(int offset) => DateTime.utc(
      today.year,
      today.month,
      today.day + offset,
    ).toIso8601String().substring(0, 10);
    final rows =
        await ref.watch(apiProvider).get('/schedule?from=${day(-_range)}&to=${day(_range)}')
            as List;
    return [
      for (final row in rows)
        if (row['kind'] == 'SESSION' && row['status'] != 'CANCELLED' && row['childId'] != null)
          TeacherSession.fromJson(row as Map<String, dynamic>),
    ];
  },
);

const _range = 60;

final sessionReportsProvider = Provider(SessionReports.new);

class SessionReports {
  const SessionReports(this._ref);

  final Ref _ref;

  /// Skor mulai dari sini dicatat sebagai kemajuan, dan sampai [_low] sebagai perhatian.
  static const _high = 4;
  static const _low = 2;

  /// Unggah foto kegiatan. Mengembalikan alamatnya.
  Future<String> uploadPhoto(XFile photo) => _ref.read(apiProvider).upload(photo, 'laporan');

  /// Kirim laporan mingguan atau laporan akhir ke chat orang tua. `false` = tulisannya terkirim,
  /// tapi fotonya belum.
  Future<bool> sendToChat(String chatId, String text, List<XFile> photos) async {
    // foto diunggah dulu supaya kegagalannya tidak meninggalkan laporan setengah jadi
    final urls = [for (final photo in photos) await uploadPhoto(photo)];
    final chat = _ref.read(chatThreadsProvider.notifier);
    await chat.sendText(chatId, text);
    try {
      for (final url in urls) {
        await chat.sendPhoto(chatId, url);
      }
      return true;
    } on Exception {
      return false;
    }
  }

  /// Kirim laporan harian; sesinya otomatis tercatat selesai.
  Future<void> send(
    TeacherSession session, {
    required List<String> activities,
    required Map<String, int> scores,
    required String note,
    String? photoUrl,
  }) async {
    final attention = [
      for (final MapEntry(:key, :value) in scores.entries)
        if (value <= _low) key,
    ];
    await _ref.read(apiProvider).post('/sessions/${session.id}/report', {
      'dailyNote': note,
      'achievement': 'Aktivitas: ${activities.join(', ')}',
      'improved': [
        for (final MapEntry(:key, :value) in scores.entries)
          if (value >= _high) key,
      ],
      'attention': attention,
      'needsAttention': attention.isNotEmpty,
      'scores': [
        for (final MapEntry(:key, :value) in scores.entries) {'aspect': key, 'value': value},
      ],
      'photos': [
        if (photoUrl != null) {'url': photoUrl, 'caption': activities.join(', ')},
      ],
    });
    _ref
      ..invalidate(teacherSessionsProvider)
      ..invalidate(teacherHomeProvider)
      ..invalidate(engagementsProvider)
      ..invalidate(childReportsProvider(session.childId));
  }
}
