import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Microsoft Clarity on the web client (EG-837).
///
/// Presence checks, like the GA4 tag's: `web/index.html` is served as it
/// stands, and nothing in Dart would notice the tag gone.
void main() {
  late String index;
  late String clarity;

  setUpAll(() {
    index = File('web/index.html').readAsStringSync();

    final start = index.indexOf('ziuaibtw8z');

    clarity = start == -1
        ? ''
        : index.substring(
            index.lastIndexOf('<script>', start),
            index.indexOf('</script>', start),
          );
  });

  test('the page loads the ziuaibtw8z Clarity project', () {
    expect(clarity, contains("'https://www.clarity.ms/tag/'"));
    expect(clarity, contains("'ziuaibtw8z'"));
  });

  test('it queues calls made before the loader arrives, as Clarity gives it', () {
    expect(
      clarity,
      contains(
        'window.clarity = window.clarity || function () {\n'
        '        (window.clarity.q = window.clarity.q || []).push(arguments);\n'
        '      };',
      ),
    );
  });

  test('only the production host loads it, so local runs send nothing', () {
    expect(clarity, contains(r'/^(www\.)?playinchess\.com$/'));
  });

  test('it is in the head, before the app boots', () {
    final tag = index.indexOf('ziuaibtw8z');

    expect(tag, isNot(-1));
    expect(tag, lessThan(index.indexOf('</head>')));
  });
}
