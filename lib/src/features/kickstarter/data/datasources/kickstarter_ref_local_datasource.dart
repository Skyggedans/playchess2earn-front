import 'package:playchess2earn/src/features/kickstarter/domain/first_touch_ref.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the visitor's Kickstarter referral tag between visits (EG-874), on
/// the first-touch rule of [firstTouch].
///
/// Plain preferences, as the invite code is: a tag is printed in public links
/// and names a creator, never the visitor.
class KickstarterRefLocalDataSource {
  const KickstarterRefLocalDataSource();

  static const _tagKey = 'kickstarter_ref_tag';
  static const _atKey = 'kickstarter_ref_at';

  /// Records a visit that came with [tag] (null: none), keeping an earlier
  /// tag that is still inside its window.
  Future<void> remember(String? tag, {required DateTime now}) async {
    final prefs = await SharedPreferences.getInstance();
    final kept = firstTouch(stored: _read(prefs), incoming: tag, now: now);

    if (kept == null) {
      await prefs.remove(_tagKey);
      await prefs.remove(_atKey);

      return;
    }

    await prefs.setString(_tagKey, kept.tag);
    await prefs.setInt(_atKey, kept.at.millisecondsSinceEpoch);
  }

  /// The tag that is the visitor's now, or null.
  Future<String?> current({required DateTime now}) async {
    final prefs = await SharedPreferences.getInstance();
    final stored = _read(prefs);

    if (stored == null || stored.isExpiredAt(now)) return null;

    return stored.tag;
  }

  FirstTouchRef? _read(SharedPreferences prefs) {
    final tag = prefs.getString(_tagKey);
    final at = prefs.getInt(_atKey);

    if (tag == null || at == null) return null;

    return FirstTouchRef(
      tag: tag,
      at: DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
    );
  }
}
