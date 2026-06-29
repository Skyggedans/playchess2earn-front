/// A resolved chunk of message text — plain text, or a `@mention` of
/// [mentioned] (the matched nickname).
typedef ChatTextSegment = ({String text, String? mentioned});

/// Shared `@mention` parsing used by the input autocomplete and the message
/// renderer. Because nicknames may contain spaces and non-ASCII letters, a
/// mention can't be tokenised by a generic pattern — it is resolved against the
/// known set of nicknames (longest match wins).
abstract final class ChatMentions {
  // The handle prefix being typed at the caret: a bare `@` followed by a run
  // with no spaces (the user types a prefix, then picks the full name).
  static final _trailingQuery = RegExp(r'@([^\s@]*)$');

  /// The handle prefix being typed at the end of [text], or null when the caret
  /// isn't in a mention.
  static String? trailingQuery(String text) =>
      _trailingQuery.firstMatch(text)?.group(1);

  /// Replace the trailing `@prefix` in [text] with `@nickname ` (trailing space).
  static String completeTrailing(String text, String nickname) =>
      text.replaceFirst(_trailingQuery, '@$nickname ');

  /// Split [text] into ordered segments, marking each `@` immediately followed
  /// by one of [nicknames] (case-insensitive, longest match) as a mention.
  static List<ChatTextSegment> resolve(String text, Set<String> nicknames) {
    // Longest-first so the regex alternation (greedy, left-to-right) prefers
    // the longest matching nickname at each `@`.
    final present = nicknames.where((n) => n.isNotEmpty).toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    if (present.isEmpty) {
      return text.isEmpty ? [] : [(text: text, mentioned: null)];
    }

    // Recover the canonical nickname (original casing) from a matched run.
    final canonical = Map.fromEntries(
      present.map((nickname) => MapEntry(nickname.toLowerCase(), nickname)),
    );

    final mention = RegExp(
      '@(${present.map(RegExp.escape).join('|')})',
      caseSensitive: false,
      unicode: true,
    );

    final segments = <ChatTextSegment>[];

    text.splitMapJoin(
      mention,
      onMatch: (m) {
        segments.add((text: m[0]!, mentioned: canonical[m[1]!.toLowerCase()]));

        return '';
      },
      onNonMatch: (other) {
        if (other.isNotEmpty) {
          segments.add((text: other, mentioned: null));
        }

        return '';
      },
    );

    return segments;
  }
}
