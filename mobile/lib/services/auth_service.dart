import 'package:cross_file/cross_file.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/registration.dart';
import 'api_client.dart';
import 'api_errors.dart';
import 'session.dart';
import 'token_store.dart';

final authProvider = Provider<AuthService>(AuthService.new);

class AuthService {
  AuthService(this._ref);

  final Ref _ref;

  ApiClient get _api => _ref.read(apiProvider);
  TokenStore get _tokens => _ref.read(tokenStoreProvider);
  SessionNotifier get _session => _ref.read(sessionProvider.notifier);

  /// Pulihkan sesi tersimpan saat aplikasi dibuka.
  Future<void> restore() async {
    if (await _session.restore() != null && await _tokens.read() == null) _session.clear();
  }

  /// Cocokkan sesi tersimpan dengan server. Akun yang tidak berlaku lagi dikeluarkan;
  /// saat offline sesi tetap dipakai.
  Future<void> refresh() async {
    if (_ref.read(sessionProvider) == null) return;
    try {
      final data = await _api.get('/auth/me');
      final session = Session.fromUser(data['user'] as Map<String, dynamic>);
      if (session != null && _ref.read(sessionProvider) != null) _session.set(session);
    } on ApiException catch (error) {
      if (error.status == 401 || error.status == 403) await signOut();
    }
  }

  /// Masuk dengan email atau nomor HP.
  Future<Session> signIn(String contact, String password) async => _start(
    await _api.post('/auth/login', {'contact': contact.trim(), 'password': password}, retry: true),
  );

  Future<void> signOut() async {
    await _tokens.write(null);
    _session.clear();
  }

  /// Pesan kalau email/HP sudah terdaftar. Bila server tidak bisa dihubungi, pendaftaran
  /// boleh lanjut karena dicek lagi saat dikirim.
  Future<String?> contactTaken(String contact) async {
    try {
      final data = await _api.post('/auth/check-contact', {'contact': contact.trim()}, retry: true);
      if (data['available'] == true) return null;
      return data['message'] as String? ?? 'Email / nomor HP sudah terdaftar, silakan login.';
    } on ApiException {
      return null;
    }
  }

  Future<Session> registerParent(Registration form) async {
    final child = form.child;
    final data = await _register(form, {
      'role': 'PARENT',
      'child': {
        'name': child.name.split(' ').first,
        'fullName': child.name,
        'birthDate': ?_isoDate(child.birthDate),
        'gender': ?child.gender?.name.toUpperCase(),
        'schoolLevel': ?child.schoolLevel?.label,
        'domicile': child.domicile.isEmpty ? form.domicile : child.domicile,
        'conditions': child.conditions.toList(),
      },
    });
    await _tokens.write(data['token'] as String);
    // file diunggah setelah akun jadi karena butuh token
    if (form.ktp case final XFile ktp) {
      await _api.patch('/auth/me', {'ktpUrl': await _api.upload(ktp, 'ktp')});
    }
    if (child.medicalRecord case final XFile record) {
      if (await _firstChildId(data) case final String id) {
        await _api.patch('/children/$id', {
          'medicalRecordUrl': await _api.upload(record, 'rekam-medis'),
        });
      }
    }
    return _start(data);
  }

  /// Akun langsung bisa dipakai masuk; pendampingan dibuka setelah diverifikasi.
  Future<void> registerTeacher(Registration form) async {
    final teacher = form.teacher;
    final data = await _register(form, {'role': 'TEACHER'});
    await _tokens.write(data['token'] as String);
    await _api.patch('/teachers/me', {
      'education': [
        ?teacher.education,
        teacher.major,
        teacher.institution,
      ].where((part) => part.isNotEmpty).join(' · '),
      'experienceYears': teacher.experience?.years ?? 0,
      if (teacher.bio.isNotEmpty) 'about': teacher.bio,
      'specializations': teacher.specializations.toList(),
    });
    for (final (file, type, folder) in [
      (form.ktp, 'KTP', 'ktp'),
      (teacher.diploma, 'IJAZAH', 'ijazah'),
      (teacher.certificate, 'SERTIFIKAT', 'sertifikat'),
      (teacher.cv, 'CV', 'cv'),
    ]) {
      if (file == null) continue;
      await _api.post('/teachers/me/documents', {
        'type': type,
        'url': await _api.upload(file, folder),
      });
    }
    // pendaftaran selesai → kembali ke halaman masuk
    await _tokens.write(null);
  }

  /// Kirim kode 6 digit ke email.
  Future<void> requestPasswordReset(String email) =>
      _api.post('/auth/forgot-password', {'email': email});

  /// Kode dan kata sandi baru → langsung masuk.
  Future<Session> resetPassword(String email, String code, String newPassword) async => _start(
    await _api.post('/auth/reset-password', {
      'email': email,
      'code': code,
      'newPassword': newPassword,
    }),
  );

  Future<Session> _start(dynamic data) async {
    final session = Session.fromUser(data['user'] as Map<String, dynamic>);
    if (session == null) {
      throw const ApiException(403, 'Akun admin hanya bisa dipakai di web admin.');
    }
    await _tokens.write(data['token'] as String);
    _session.set(session);
    return session;
  }

  /// Aman bila koneksi putus di tengah jalan. Kalau server menjawab "sudah terdaftar" karena
  /// percobaan sebelumnya sebenarnya sudah masuk, akun itu dipakai dengan kata sandi yang sama.
  /// Hanya pemilik akun yang tahu sandinya, jadi email/HP milik orang lain tetap ditolak.
  Future<dynamic> _register(Registration form, Map<String, Object?> extra) async {
    try {
      return await _api.post('/auth/register', {
        'fullName': form.fullName,
        'contact': form.contact,
        'password': form.password,
        if (form.domicile.isNotEmpty) 'domicile': form.domicile,
        ...extra,
      }, retry: true);
    } on ApiException catch (error) {
      if (error.status != 409) rethrow;
      final dynamic existing;
      try {
        existing = await _api.post('/auth/login', {
          'contact': form.contact,
          'password': form.password,
        }, retry: true);
      } on ApiException {
        throw error;
      }
      // akun lama dengan peran berbeda bukan hasil pendaftaran ini
      if (existing['user']['role'] != extra['role']) rethrow;
      return existing;
    }
  }

  Future<String?> _firstChildId(dynamic data) async {
    if (data['children'] case [{'id': final String id}, ...]) return id;
    // jawaban dari login tidak membawa daftar anak
    try {
      final children = await _api.get('/children');
      return children is List && children.isNotEmpty ? children.first['id'] as String : null;
    } on ApiException {
      return null;
    }
  }
}

String? _isoDate(DateTime? date) => date == null
    ? null
    : '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';
