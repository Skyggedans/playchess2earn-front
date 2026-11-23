import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

void main() {
  test(
    'the variants guide, careers, contact and the blog have addresses of their own',
    () {
      expect(const VariantsGuideRoute().location, '/variants');
      expect(const CareersRoute().location, '/careers');
      expect(const ContactRoute().location, '/contact');
      expect(const BlogRoute().location, '/blog');
      expect(
        const BlogPostRoute('how-playinchess-was-built').location,
        '/blog/how-playinchess-was-built',
      );
    },
  );

  test('the content pages are shell pages, with the app bar', () {
    for (final location in const [
      '/variants',
      '/careers',
      '/contact',
      '/contact',
      '/blog',
      '/blog/how-playinchess-was-built',
    ]) {
      expect(
        RootShellRouteData.wrapShellChild(location, location, const SizedBox()),
        isA<MainScaffold>(),
        reason: location,
      );
    }
  });

  for (final location in const [
    '/variants',
    '/careers',
    '/contact',
    '/blog',
    '/blog/how-playinchess-was-built',
  ]) {
    test('a signed-out visitor reads $location without signing in', () {
      expect(
        resolveRedirect(
          location: location,
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        isNull,
      );
    });
  }
}
