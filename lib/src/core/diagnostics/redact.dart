/// A collection whose next segment is a single item, and the few children
/// that are not items but sub-collections or actions of their own.
///
/// Over-masking is the safe failure: a static child added to the API later
/// and missing here turns into `{id}` and loses distinctness, never privacy.
const _keyed = <String, ({String placeholder, Set<String> keep})>{
  'devices': (placeholder: '{token}', keep: {}),
  'reset-password': (placeholder: '{token}', keep: {}),
  'emailconfirm': (placeholder: '{token}', keep: {}),
  'confirm': (placeholder: '{token}', keep: {'resend'}),
  'referral': (placeholder: '{code}', keep: {'claim', 'leaderboard'}),
  'join': (placeholder: '{code}', keep: {}),
  't': (placeholder: '{code}', keep: {}),
  'by-code': (placeholder: '{slug}', keep: {}),
  'brands': (placeholder: '{slug}', keep: {'mission-templates'}),
  'sponsors': (placeholder: '{slug}', keep: {'packages', 'placements'}),
  'user': (placeholder: '{id}', keep: {'@me', 'confirm', 'password'}),
  'game': (placeholder: '{id}', keep: {'history', 'pgn'}),
  'lobby': (
    placeholder: '{id}',
    keep: {'challenge', 'challenges', 'commission'},
  ),
  'matchmaking': (placeholder: '{id}', keep: {}),
  'sessions': (placeholder: '{id}', keep: {}),
  'players': (placeholder: '{id}', keep: {'stats', 'top-earners'}),
  'tournaments': (
    placeholder: '{id}',
    keep: {'calendar', 'config', 'leaderboard', 'record', 'by-code'},
  ),
};

final _digits = RegExp(r'^\d+$');

/// Six-plus characters mixing letters and digits: an id whatever precedes it.
final _opaque = RegExp(r'^(?=.*\d)(?=.*[A-Za-z])[A-Za-z0-9_-]{6,}$');

/// A request path with everything that points at a person or a thing taken
/// out, so it can be stored, logged and grouped on.
///
/// The query goes entirely — it is where tokens and search terms live. An
/// all-digit segment is a database id; a segment after a known collection
/// (`/user/andrii`, `/game/9je9uqI5`, `/devices/<push token>`) is masked by
/// what it is; and any longer segment that mixes letters and digits is an
/// opaque id whoever owns it. Static words stay, so `GET /lobby` and
/// `GET /players/stats` remain two sources.
String redactPath(String path) {
  final bare = path.split(RegExp('[?#]')).first;
  final segments = bare.split('/');

  final redacted = segments.indexed.map((entry) {
    final (index, segment) = entry;

    if (segment.isEmpty) return segment;

    if (_digits.hasMatch(segment)) return '{id}';

    final parent = index == 0 ? null : _keyed[segments[index - 1]];

    if (parent != null && !parent.keep.contains(segment)) {
      return parent.placeholder;
    }

    if (_opaque.hasMatch(segment)) return '{id}';

    return segment;
  });

  return redacted.join('/');
}
