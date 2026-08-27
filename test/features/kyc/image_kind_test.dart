import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/image_kind.dart';

List<int> _padded(List<int> header) => [
  ...header,
  ...List.filled((12 - header.length).clamp(0, 12), 0),
];

void main() {
  test('a JPEG is a JPEG', () {
    expect(sniffImageContentType(_padded([0xFF, 0xD8, 0xFF])), 'image/jpeg');
  });

  test('a PNG is a PNG', () {
    expect(
      sniffImageContentType(_padded([0x89, 0x50, 0x4E, 0x47])),
      'image/png',
    );
  });

  test('a WebP is a WebP', () {
    expect(
      sniffImageContentType([
        ...'RIFF'.codeUnits,
        0,
        0,
        0,
        0,
        ...'WEBP'.codeUnits,
      ]),
      'image/webp',
    );
  });

  test('an iPhone photo is named rather than left unknown', () {
    // This is the single largest source of "why was my photo rejected": iOS
    // shoots HEIC by default and nothing in this stack decodes it. Naming it
    // is what lets the screen say which setting to change.
    expect(
      sniffImageContentType([0, 0, 0, 24, ...'ftypheic'.codeUnits]),
      'image/heic',
    );
    expect(
      sniffImageContentType([0, 0, 0, 24, ...'ftypmif1'.codeUnits]),
      'image/heic',
    );
  });

  test('a PDF renamed to .jpg is not a JPEG', () {
    expect(sniffImageContentType(_padded('%PDF-1.7'.codeUnits)), isNull);
  });

  test('an SVG is not an image as far as this is concerned', () {
    expect(sniffImageContentType('<svg xmlns='.codeUnits), isNull);
  });

  test('a file too short to have a header is refused, not guessed at', () {
    expect(sniffImageContentType([0xFF, 0xD8]), isNull);
  });
}
