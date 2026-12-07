/// The first-touch referral of the Kickstarter campaign (EG-874): the creator
/// whose link brought a visitor first is the one credited, for 30 days.
library;

/// How long a referral tag stays the visitor's.
const firstTouchWindow = Duration(days: 30);

final _tagPattern = RegExp(r'^[a-z0-9][a-z0-9-]{0,63}$');

/// A referral tag and when it was first seen.
final class FirstTouchRef {
  const FirstTouchRef({required this.tag, required this.at});

  final String tag;
  final DateTime at;

  bool isExpiredAt(DateTime now) => now.difference(at) > firstTouchWindow;

  @override
  bool operator ==(Object other) =>
      other is FirstTouchRef && other.tag == tag && other.at == at;

  @override
  int get hashCode => Object.hash(tag, at);

  @override
  String toString() => 'FirstTouchRef($tag, $at)';
}

/// The tag to keep after a visit that brought [incoming] (null: no `?ref=`)
/// over the [stored] one: the stored tag while it is inside its window,
/// otherwise the incoming one if it is well formed, otherwise none.
FirstTouchRef? firstTouch({
  required FirstTouchRef? stored,
  required String? incoming,
  required DateTime now,
}) {
  if (stored != null && !stored.isExpiredAt(now)) return stored;

  final tag = incoming?.trim().toLowerCase();

  if (tag == null || !_tagPattern.hasMatch(tag)) return null;

  return FirstTouchRef(tag: tag, at: now);
}
