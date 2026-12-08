/// The coach's answer as it should be read aloud (EG-897): the markdown it
/// writes — bold, italics, code, headings, bullets — dropped, so a voice does
/// not say "asterisk", and every line ended as a sentence so the voice pauses
/// between them.
///
/// Numbered lines are left alone: "2. Qh5" is a move, not a list.
String speakableCoachText(String text) {
  final lines = text
      .split('\n')
      .map(_speakableLine)
      .where((line) => line.isNotEmpty)
      .toList();

  return lines.indexed
      .map((entry) {
        final (index, line) = entry;
        final isLast = index == lines.length - 1;

        return isLast || _sentenceEnd.hasMatch(line) ? line : '$line.';
      })
      .join(' ');
}

final _heading = RegExp(r'^#{1,6}\s+');
final _bullet = RegExp(r'^[-*+]\s+');
final _strong = RegExp(r'(\*\*|__)(.+?)\1');
final _emphasis = RegExp(r'(?<![\w*])([*_])(?!\s)(.+?)(?<!\s)\1(?![\w*])');
final _code = RegExp('`+');
final _sentenceEnd = RegExp(r'[.!?:;…]$');

String _speakableLine(String line) => line
    .trim()
    .replaceFirst(_heading, '')
    .replaceFirst(_bullet, '')
    .replaceAllMapped(_strong, (match) => match[2]!)
    .replaceAllMapped(_emphasis, (match) => match[2]!)
    .replaceAll(_code, '')
    .trim();
