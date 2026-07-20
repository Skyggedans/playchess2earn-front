import 'package:shared_preferences/shared_preferences.dart';

/// Holds a referral code between opening `/join/{code}` and finishing signup.
///
/// This exists because Google signup is a server-side OAuth2 redirect — the
/// account is created inside Spring's OAuth2 machinery, with no request body to
/// carry a code. So the code has to survive a full round trip out of the app
/// and back. Once that machinery is needed for Google, the password path uses
/// it too: one attribution route that is always exercised beats two that can
/// drift apart.
///
/// Plain preferences, not secure storage: an invite code is meant to be shared.
class PendingReferralLocalDataSource {
  const PendingReferralLocalDataSource();

  static const _key = 'pending_referral_code';

  Future<void> write(String code) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_key, code);
  }

  Future<String?> read() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_key);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_key);
  }
}
