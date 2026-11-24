import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The web image keeps every source map out of the nginx root.
///
/// The translations made dart2js emit deferred parts, each with its own
/// `main.dart.js_N.part.js.map`, and the builder only moved
/// `main.dart.js.map` — so its own guard failed the stand deploy of
/// e1b79dad (EG-808). Read off the Dockerfile, because the image build is what
/// a deploy runs and there is no image to build in a test.
void main() {
  late String dockerfile;

  setUpAll(() => dockerfile = File('Dockerfile').readAsStringSync());

  test('the builder moves every map dart2js emits, parts included', () {
    expect(
      dockerfile,
      contains(r'find build/web -name "*.map"'),
      reason: 'all maps, not only main.dart.js.map',
    );
    expect(dockerfile, isNot(contains('RUN mv build/web/main.dart.js.map')));
  });

  test('the guard still refuses a map left under the nginx root', () {
    expect(
      dockerfile,
      contains(r'''[ -z "$(find build/web -name '*.map')" ]'''),
    );
  });

  test('every map is filed outside the root under the build id', () {
    expect(
      dockerfile,
      contains(
        r'COPY --from=builder /app/maps/ /usr/share/pc2e/maps/${BUILD_ID:-dev}/',
      ),
    );
    expect(
      dockerfile,
      contains(
        r'COPY --from=builder /app/maps/main.dart.js.map /usr/share/pc2e/maps/${BUILD_ID:-dev}.map',
      ),
      reason: 'tool/symbolicate.dart reads <sha>.map for the main script',
    );
  });
}
