import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

final tokenStoreProvider = Provider<TokenStore>((ref) => SecureTokenStore());

abstract interface class TokenStore {
  Future<String?> read();

  /// `null` = hapus.
  Future<void> write(String? token);
}

/// Token login, disimpan terenkripsi di perangkat.
class SecureTokenStore implements TokenStore {
  static const _key = 'dubidu.token';
  static const _storage = FlutterSecureStorage();

  String? _cached;
  bool _loaded = false;

  @override
  Future<String?> read() async {
    if (!_loaded) {
      try {
        _cached = await _storage.read(key: _key);
      } catch (_) {
        _cached = null; // penyimpanan rusak → dianggap belum masuk
      }
      _loaded = true;
    }
    return _cached;
  }

  @override
  Future<void> write(String? token) async {
    _cached = token;
    _loaded = true;
    if (token != null) return _storage.write(key: _key, value: token);
    try {
      await _storage.delete(key: _key);
    } catch (_) {
      // gagal menghapus tidak boleh menghalangi pengguna keluar
    }
  }
}
