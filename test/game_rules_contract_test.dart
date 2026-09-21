// The game-rules contract, client side. docs/game-rules.md names, for each
// rule id, the Dart test that pins it; that test carries the id as the prefix
// of its name (`GR-FRAME-01: …`) and its file carries the `game-rules` tag.
// This test reads the two side by side — the document as text, the tests as
// source — so a contract test cannot be deleted, renamed away from its rule
// or left out of the tagged run without the document changing in the same
// commit. The rules' wording is owned by the backend repository's copy of the
// document; the ids are shared.
@Tags(['game-rules'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _document = 'docs/game-rules.md';
const _emptyCell = '—';
const _tag = "@Tags(['game-rules'])";

final _row = RegExp(r'^\|\s*(GR-[A-Z]+-\d+)\s*\|(.*)\|\s*$');

/// A `test(` or `testWidgets(` whose name starts with a rule id; the name
/// may sit on the line after the parenthesis, as dart format leaves it.
final _contractTest = RegExp(
  '(?:test|testWidgets)\\(\\s*([\'"])(GR-[A-Z]+-\\d+): (.*?)\\1',
  multiLine: true,
);

class _Row {
  const _Row({
    required this.id,
    required this.rule,
    required this.file,
    required this.name,
  });

  final String id;
  final String rule;
  final String? file;
  final String? name;
}

class _Found {
  const _Found({
    required this.id,
    required this.file,
    required this.name,
    required this.isTagged,
  });

  final String id;
  final String file;
  final String name;
  final bool isTagged;

  String get reference => '$file · $name';
}

String _cell(String raw) {
  final trimmed = raw.trim();
  final unquoted =
      trimmed.startsWith('`') && trimmed.endsWith('`') && trimmed.length > 1
      ? trimmed.substring(1, trimmed.length - 1)
      : trimmed;

  return unquoted;
}

List<_Row> _readRows() {
  final file = File(_document);

  if (!file.existsSync()) return const [];

  return file.readAsLinesSync().map(_row.firstMatch).nonNulls.map((match) {
    final cells = match.group(2)!.split('|').map(_cell).toList();
    final testFile = cells.elementAtOrNull(1);
    final testName = cells.elementAtOrNull(2);

    return _Row(
      id: match.group(1)!,
      rule: cells.elementAtOrNull(0) ?? '',
      file: testFile == null || testFile.isEmpty || testFile == _emptyCell
          ? null
          : testFile,
      name: testName == null || testName.isEmpty || testName == _emptyCell
          ? null
          : testName,
    );
  }).toList();
}

List<_Found> _scanTests() {
  final files =
      Directory('test')
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('_test.dart'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));

  return files.expand((file) {
    final source = file.readAsStringSync();
    final isTagged = source.contains(_tag);

    return _contractTest
        .allMatches(source)
        .map(
          (match) => _Found(
            id: match.group(2)!,
            file: file.path,
            name: match.group(3)!,
            isTagged: isTagged,
          ),
        );
  }).toList();
}

void main() {
  late final List<_Row> rows;
  late final List<_Found> found;

  setUpAll(() {
    rows = _readRows();
    found = _scanTests();
  });

  test('the contract is there and is not empty', () {
    // A guard that quietly matches nothing is worse than no guard: an empty
    // document and no prefixed tests would agree perfectly.
    expect(
      File(_document).existsSync(),
      isTrue,
      reason: '$_document is the game-rules contract and it is missing',
    );
    expect(
      rows,
      isNotEmpty,
      reason: '$_document has no contract rows (| GR-… | … |)',
    );
    expect(found, isNotEmpty, reason: 'no test under test/ is named GR-…: …');
  });

  test(
    'every rule the document pins to a client test is carried by exactly that test',
    () {
      final byId = {for (final f in found) f.id: f};
      final problems = rows.where((row) => row.file != null).map((row) {
        final f = byId[row.id];

        if (f == null) {
          return "${row.id} is in $_document but no test is named '${row.id}: …' — "
              'prefix ${row.file} · ${row.name} or drop the row';
        }

        if (f.file != row.file || f.name != row.name) {
          return "${row.id} is pinned to `${row.file} · ${row.name}` in $_document but the test named "
              "'${row.id}: …' is `${f.reference}` — one of them moved; change the other in the same commit";
        }

        return null;
      }).nonNulls;

      expect(problems, isEmpty);
    },
  );

  test('every prefixed test is a rule in the document', () {
    final documented = rows
        .where((row) => row.file != null)
        .map((row) => row.id)
        .toSet();
    final problems = found
        .where((f) => !documented.contains(f.id))
        .map(
          (f) =>
              '${f.id} is on `${f.reference}` but not in $_document — add the row (id, rule, file, test)',
        );

    expect(problems, isEmpty);
  });

  test('an id names one rule and one test', () {
    final rowIds = rows.map((row) => row.id).toList();
    final duplicateRows = rowIds
        .where((id) => rowIds.where((other) => other == id).length > 1)
        .toSet();
    final foundIds = found.map((f) => f.id).toList();
    final duplicateTests = found
        .where((f) => foundIds.where((other) => other == f.id).length > 1)
        .map((f) => '${f.id} on ${f.reference}');

    expect(duplicateRows, isEmpty, reason: 'ids listed twice in $_document');
    expect(duplicateTests, isEmpty, reason: 'ids on more than one test');
  });

  test('every row states its rule', () {
    final blank = rows.where((row) => row.rule.isEmpty).map((row) => row.id);

    expect(blank, isEmpty, reason: 'rows with no rule text in $_document');
  });

  test("every file with a contract test carries the game-rules tag", () {
    // Without the tag `flutter test --tags game-rules` skips the file and the
    // contract step goes green having run nothing.
    final untagged = found.where((f) => !f.isTagged).map((f) => f.file).toSet();

    expect(
      untagged,
      isEmpty,
      reason: "files with a GR-… test but no $_tag / library; header",
    );
  });
}
