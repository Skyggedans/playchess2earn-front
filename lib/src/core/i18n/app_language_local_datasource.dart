import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The language the player chose, remembered on this device (EG-804).
///
/// A device preference, as the board's sounds and the game screen layout
/// are: a guest picks one too, and the account has no language of its own on
/// the server. Nothing stored — a first visit — reads null, and so does a
/// code this build no longer offers, so the device's own language decides.
class AppLanguageLocalDataSource {
  const AppLanguageLocalDataSource();

  static const _key = 'app_language';

  Future<AppLanguage?> read() async {
    final prefs = await SharedPreferences.getInstance();

    return AppLanguage.fromTag(prefs.getString(_key));
  }

  Future<void> write(AppLanguage language) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_key, language.code);
  }
}
