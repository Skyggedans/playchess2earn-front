import 'package:cookie_jar/cookie_jar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:playchess2earn/src/core/storage/providers/storage.dart';

class CookieRepository implements Storage {
  CookieRepository(this._ref);

  final Ref _ref;

  FlutterSecureStorage get _secureStorage => _ref.read(secureStorageProvider);

  @override
  Future<void> init(bool persistSession, bool ignoreExpires) async {}

  @override
  Future<String?> read(String key) async {
    return _secureStorage.read(key: 'cookie.$key');
  }

  @override
  Future<void> write(String key, String value) async {
    await _secureStorage.write(key: 'cookie.$key', value: value);
  }

  @override
  Future<void> delete(String key) async {
    await _secureStorage.delete(key: 'cookie.$key');
  }

  @override
  Future<void> deleteAll(List<String> keys) async {
    final futures = keys
        .map((key) => _secureStorage.delete(key: 'cookie.$key'))
        .toList();

    await Future.wait(futures);
  }
}
