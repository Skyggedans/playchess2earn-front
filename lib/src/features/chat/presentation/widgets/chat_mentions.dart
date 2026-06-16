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
    final byLengthDesc = nicknames.where((n) => n.isNotEmpty).toList()
      ..sort((a, b) => b.length.compareTo(a.length));

    final segments = <ChatTextSegment>[];
    final buffer = StringBuffer();

    void flush() {
      if (buffer.isNotEmpty) {
        segments.add((text: buffer.toString(), mentioned: null));
        buffer.clear();
      }
    }

    var i = 0;

    while (i < text.length) {
      if (text[i] == '@') {
        final rest = text.substring(i + 1).toLowerCase();
        final matched = byLengthDesc.firstWhere(
          (nickname) => rest.startsWith(nickname.toLowerCase()),
          orElse: () => '',
        );

        if (matched.isNotEmpty) {
          flush();
          segments.add((
            text: text.substring(i, i + 1 + matched.length),
            mentioned: matched,
          ));
          i += 1 + matched.length;

          continue;
        }
      }

      buffer.write(text[i]);
      i++;
    }

    flush();

    return segments;
  }
}
