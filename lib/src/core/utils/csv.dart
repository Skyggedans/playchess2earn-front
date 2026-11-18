/// [rows] as an RFC 4180 CSV document: comma-separated, every line ended by a
/// CRLF, a field quoted when it holds a comma, a quote or a line break, and the
/// quotes inside it doubled.
String csvOf(Iterable<List<String>> rows) =>
    rows.map((row) => '${row.map(_csvField).join(',')}\r\n').join();

String _csvField(String value) => value.contains(RegExp('[",\r\n]'))
    ? '"${value.replaceAll('"', '""')}"'
    : value;
