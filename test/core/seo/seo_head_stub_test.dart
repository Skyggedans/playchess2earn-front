import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/seo/seo_head.dart';
import 'package:playchess2earn/src/core/seo/seo_meta.dart';

void main() {
  test('applySeoMeta is an inert no-op off the web', () {
    const meta = SeoMeta(
      title: 'PlayChess2Earn',
      description: 'desc',
      canonicalUrl: 'https://playchess2earn.com/@magnus',
      ogImageUrl: 'https://playchess2earn.com/og-default.png',
    );

    expect(() => applySeoMeta(meta), returnsNormally);
  });
}
