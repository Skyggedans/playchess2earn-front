import 'package:cookie_jar/cookie_jar.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CookieRepository implements Storage {
  CookieRepository(this.sharedPrefs);

  final SharedPreferences sharedPrefs;

  @override
  Future<void> init(bool persistSession, bool ignoreExpires) async {}

  @override
  Future<String?> read(String key) async {
    return sharedPrefs.getString('cookie.$key');
  }

  @override
  Future<void> write(String key, String value) async {
    await sharedPrefs.setString('cookie.$key', value);
  }

  @override
  Future<void> delete(String key) async {
    await sharedPrefs.remove('cookie.$key');
  }

  @override
  Future<void> deleteAll(List<String> keys) async {
    final futures =
        keys.map((key) => sharedPrefs.remove('cookie.$key')).toList();

    await Future.wait(futures);
  }
}
