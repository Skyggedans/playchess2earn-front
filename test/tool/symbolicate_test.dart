import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:source_maps/source_maps.dart';
import 'package:source_span/source_span.dart';

import '../../tool/symbolicate.dart';

/// A one-entry map for `main.dart.js`, built the way dart2js builds the real
/// one (paths relative to the compiler's output directory, 0-based
/// positions): JS line 2 column 4 was `Foo.bar` at lib/foo.dart line 10
/// column 3.
SingleMapping _tinyMap() {
  final builder = SourceMapBuilder()
    ..addLocation(
      SourceLocation(0, sourceUrl: '../../../lib/foo.dart', line: 9, column: 2),
      SourceLocation(0, sourceUrl: 'main.dart.js', line: 1, column: 3),
      'Foo.bar',
    );

  return parse(jsonEncode(builder.build('main.dart.js'))) as SingleMapping;
}

void main() {
  group('parseJsFrame', () {
    test('reads a Chrome frame and drops the ?v= cache-buster', () {
      expect(
        parseJsFrame(
          '    at A.n (https://playchess2earn.com/main.dart.js?v=81e8d0ee:1234:56)',
        ),
        (script: 'main.dart.js', line: 1234, column: 56),
      );
    });

    test('reads an anonymous Chrome frame', () {
      expect(
        parseJsFrame(
          '    at https://playchess2earn.com/main.dart.js?v=abc:7:9',
        ),
        (script: 'main.dart.js', line: 7, column: 9),
      );
    });

    test('reads a Firefox/Safari frame', () {
      expect(
        parseJsFrame('A.n@https://playchess2earn.com/main.dart.js?v=abc:12:3'),
        (script: 'main.dart.js', line: 12, column: 3),
      );
    });

    test('reads a bare script without a query', () {
      expect(parseJsFrame('main.dart.js:1234:56'), (
        script: 'main.dart.js',
        line: 1234,
        column: 56,
      ));
    });

    test('keeps a deferred part file apart from the main script', () {
      expect(
        parseJsFrame('    at A.x (https://h/main.dart.js_2.part.js?v=abc:3:4)'),
        (script: 'main.dart.js_2.part.js', line: 3, column: 4),
      );
    });

    test('ignores lines that are not JS frames', () {
      expect(parseJsFrame('Bad state: boom'), isNull);
      expect(parseJsFrame('TypeError: Cannot read properties of null'), isNull);
      expect(parseJsFrame('#0      main (package:app/main.dart:3:5)'), isNull);
      expect(parseJsFrame(''), isNull);
    });

    test('needs both line and column', () {
      expect(parseJsFrame('main.dart.js?v=abc:1234'), isNull);
    });
  });

  group('describeFrame', () {
    test('maps a frame to file:line:column and the symbol, 1-based', () {
      expect(
        describeFrame((script: 'main.dart.js', line: 2, column: 4), _tinyMap()),
        'lib/foo.dart:10:3 Foo.bar',
      );
    });

    test('is null for a frame before any mapping', () {
      expect(
        describeFrame((script: 'main.dart.js', line: 1, column: 1), _tinyMap()),
        isNull,
      );
    });
  });

  group('symbolicate', () {
    test('rewrites the mapped frames in place and leaves the rest', () {
      const trace =
          'Bad state: boom\n'
          '    at A.n (https://playchess2earn.com/main.dart.js?v=81e8d0ee:2:4)\n'
          '    at A.x (https://playchess2earn.com/main.dart.js_2.part.js?v=81e8d0ee:2:4)\n'
          '    at https://playchess2earn.com/main.dart.js?v=81e8d0ee:1:1';

      expect(
        symbolicate(trace, _tinyMap()),
        'Bad state: boom\n'
        '    at A.n (lib/foo.dart:10:3 Foo.bar)\n'
        '    at A.x (https://playchess2earn.com/main.dart.js_2.part.js?v=81e8d0ee:2:4)\n'
        '    at https://playchess2earn.com/main.dart.js?v=81e8d0ee:1:1',
      );
    });

    test('accepts the JSON-escaped newlines of a copied stackTrace field', () {
      const trace =
          r'Bad state: boom\n    at A.n (https://h/main.dart.js?v=x:2:4)';

      expect(
        symbolicate(trace, _tinyMap()),
        'Bad state: boom\n    at A.n (lib/foo.dart:10:3 Foo.bar)',
      );
    });
  });
}
