import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum UserRole {
  parent('PARENT'),
  teacher('TEACHER'),
  psychologist('PSYCHOLOGIST');

  const UserRole(this.code);

  /// Nama peran di server.
  final String code;
}

/// Pengguna yang sedang masuk.
class Session {
  const Session({
    required this.id,
    required this.role,
    required this.name,
    required this.nickname,
    this.email,
    this.phone,
    this.domicile,
    this.avatarUrl,
    this.isDemo = false,
  });

  /// Dari balasan server. `null` untuk peran yang tidak memakai aplikasi ini (admin).
  static Session? fromUser(Map<String, dynamic> user) {
    final role = UserRole.values.where((role) => role.code == user['role']).firstOrNull;
    if (role == null) return null;
    final name = user['fullName'] as String;
    return Session(
      id: user['id'] as String,
      role: role,
      name: name,
      nickname: user['nickname'] as String? ?? name.split(' ').first,
      email: user['email'] as String?,
      phone: user['phone'] as String?,
      domicile: user['domicile'] as String?,
      avatarUrl: user['avatarUrl'] as String?,
      isDemo: user['isDemo'] as bool? ?? false,
    );
  }

  final String id;
  final UserRole role;
  final String name;

  /// Sapaan, misalnya "Halo, Devi".
  final String nickname;
  final String? email;
  final String? phone;
  final String? domicile;
  final String? avatarUrl;
  final bool isDemo;

  Map<String, dynamic> toUser() => {
    'id': id,
    'role': role.code,
    'fullName': name,
    'nickname': nickname,
    'email': email,
    'phone': phone,
    'domicile': domicile,
    'avatarUrl': avatarUrl,
    'isDemo': isDemo,
  };
}

/// `null` = belum masuk.
final sessionProvider = NotifierProvider<SessionNotifier, Session?>(SessionNotifier.new);

/// Sesi disimpan di perangkat supaya tetap masuk setelah aplikasi ditutup.
/// Token login disimpan terpisah dan terenkripsi, lihat `token_store.dart`.
class SessionNotifier extends Notifier<Session?> {
  static const _key = 'dubidu.session';

  @override
  Session? build() => null;

  Future<Session?> restore() async {
    try {
      final raw = await SharedPreferencesAsync().getString(_key);
      if (raw != null) state = Session.fromUser(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      state = null;
    }
    return state;
  }

  void set(Session session) {
    state = session;
    unawaited(
      SharedPreferencesAsync()
          .setString(_key, jsonEncode(session.toUser()))
          .then((_) {}, onError: (_) {}),
    );
  }

  void clear() {
    state = null;
    unawaited(SharedPreferencesAsync().remove(_key).then((_) {}, onError: (_) {}));
  }
}
