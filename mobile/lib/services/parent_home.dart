import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/child.dart';
import '../models/parent_home.dart';
import '../models/registration.dart';
import 'api_client.dart';
import 'api_errors.dart';
import 'fish_log.dart';
import 'session.dart';

/// Data akun orang tua yang sedang masuk. Dimuat ulang saat akunnya berganti.
final parentHomeProvider = AsyncNotifierProvider<ParentHomeNotifier, ParentHome>(
  ParentHomeNotifier.new,
  retry: (_, _) => null, // klien API sudah mengulang sendiri
);

/// Laporan observasi yang sudah dibuka sejak aplikasi berjalan.
final readObservationsProvider = NotifierProvider<ReadObservations, Set<String>>(
  ReadObservations.new,
);

class ReadObservations extends Notifier<Set<String>> {
  @override
  Set<String> build() {
    ref.watch(sessionProvider.select((session) => session?.id));
    return const {};
  }

  void markRead(String id) => state = {...state, id};
}

class ParentHomeNotifier extends AsyncNotifier<ParentHome> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  Future<ParentHome> build() async {
    final session = ref.watch(sessionProvider.select((s) => (id: s?.id, role: s?.role)));
    if (session.role != UserRole.parent) {
      throw const ApiException(403, 'Halaman ini hanya untuk akun orang tua.');
    }
    final [me, home, engagements, consultations] = await Future.wait<dynamic>([
      _api.get('/auth/me'),
      _api.get('/home/parent'),
      _api.get('/engagements?status=ACTIVE'),
      // hanya untuk kartu laporan observasi; gangguan di sini tidak menggagalkan beranda
      _api.get('/consultations?status=COMPLETED').onError((_, _) => const []),
    ]);

    final chatIds = {
      for (final engagement in engagements as List) engagement['id']: engagement['chatId'],
    };
    final question = home['quickQuestion'];
    final checkin = home['checkin'];
    return ParentHome(
      name: home['greeting']['name'] as String,
      points: home['points'] as int,
      unread: home['unreadNotifications'] as int,
      plus: me['plan'] != null,
      children: [for (final child in home['children'] as List) Child.fromJson(child)],
      question: question == null
          ? null
          : (
              id: question['id'] as String,
              from: question['from'] as String,
              avatarUrl: question['fromAvatarUrl'] as String?,
              text: question['text'] as String,
            ),
      teachers: [
        for (final teacher in home['activeTeachers'] as List)
          (
            id: teacher['teacherId'] as String,
            name: teacher['name'] as String,
            avatarUrl: teacher['avatarUrl'] as String?,
            next: teacher['next'] as String,
            chatId: chatIds[teacher['engagementId']] as String?,
          ),
      ],
      checkin: checkin == null ? CheckinWeek.empty() : CheckinWeek.fromJson(checkin),
      observations: [
        for (final consultation in consultations as List)
          if (consultation['result']?['observation'] != null)
            (
              id: consultation['id'] as String,
              psychologist: consultation['psychologist']['name'] as String,
              child: consultation['child']?['name'] as String? ?? '-',
            ),
      ],
    );
  }

  /// Jawab pertanyaan cepat dari teacher. Pertanyaannya hilang setelah [clearQuestion].
  Future<void> answerQuestion(QuickQuestion question, {required bool yes}) =>
      _api.post('/quick-questions/${question.id}/answer', {'answer': yes ? 'YES' : 'NO'});

  void clearQuestion() => _update((home) => home.copyWith(clearQuestion: true));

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

  /// Tambah profil anak dari dalam aplikasi (khusus Dubidu Plus).
  Future<Child> addChild(ChildRegistration form) async {
    // berkas diunggah dulu: kalau gagal, anaknya belum terlanjur dibuat
    final record = form.medicalRecord;
    final recordUrl = record == null ? null : await _api.upload(record, 'rekam-medis');
    final child = Child.fromJson(
      await _api.post('/children', {...form.toJson(), 'medicalRecordUrl': ?recordUrl}),
    );
    _update((home) => home.copyWith(children: [...home.children, child]));
    return child;
  }

  void _update(ParentHome Function(ParentHome home) change) {
    if (state.value case final home?) state = AsyncData(change(home));
  }
}
