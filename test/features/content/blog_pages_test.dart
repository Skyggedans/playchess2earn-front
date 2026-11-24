import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/content/application/blog_catalog.dart';
import 'package:playchess2earn/src/features/content/integration/pages.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';

import '../../support/pump_at.dart';

/// [finder] inside the page's own column — the site footer below it repeats
/// some of the page's names as links (EG-839).
Finder _inPage(Finder finder) =>
    find.descendant(of: find.byType(PageContent), matching: finder);

/// A real router, because the list's one action is a route: `/blog` shows the
/// list, `/blog/:slug` the post.
GoRouter _router(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    GoRoute(
      path: '/blog',
      builder: (_, _) => const Scaffold(body: BlogPage()),
    ),
    GoRoute(
      path: '/blog/:slug',
      builder: (_, state) =>
          Scaffold(body: BlogPostPage(slug: state.pathParameters['slug']!)),
    ),
    GoRoute(path: '/', builder: (_, _) => const Text('home')),
  ],
);

Future<GoRouter> _pump(
  WidgetTester tester,
  String location, {
  double width = 1280,
}) async {
  tester.view.physicalSize = Size(width, 3000);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = _router(location);

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [currentUserProvider.overrideWith((ref) async => null)],
      child: TranslationProvider(
        child: MaterialApp.router(theme: darkTheme, routerConfig: router),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return router;
}

void main() {
  final history = findBlogPost('how-playinchess-was-built');

  test('the catalog carries the platform history post', () {
    expect(blogPosts, isNotEmpty);
    expect(history, isNotNull);
    expect(
      blogPosts.map((post) => post.slug).toSet(),
      hasLength(blogPosts.length),
    );
  });

  test('the history post covers every phase of the platform', () {
    final text = [
      history!.title,
      history.summary,
      for (final section in history.sections) ...[
        section.heading,
        ...section.paragraphs,
      ],
    ].join(' ').toLowerCase();

    for (final phase in [
      '2023',
      'game',
      'lobby',
      'wallet',
      'tournament',
      'puzzle',
      'sponsor',
      'fair play',
      'gitlab',
    ]) {
      expect(text, contains(phase), reason: phase);
    }
  });

  test('an unknown slug finds no post', () {
    expect(findBlogPost('no-such-post'), isNull);
  });

  testWidgets('the list names every post, and a post opens on tap', (
    tester,
  ) async {
    final router = await _pump(tester, '/blog');

    for (final post in blogPosts) {
      expect(find.text(post.title), findsOneWidget);
    }

    await tester.tap(find.text(history!.title));
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/blog/how-playinchess-was-built',
    );
    expect(find.text(history.sections.first.heading), findsOneWidget);
  });

  testWidgets('a post renders every section heading on a phone', (
    tester,
  ) async {
    await _pump(tester, '/blog/how-playinchess-was-built', width: 390);

    expect(tester.takeException(), isNull);
    expect(find.text(history!.title), findsOneWidget);

    for (final section in history.sections) {
      expect(_inPage(find.text(section.heading)), findsOneWidget);
    }

    expect(find.textContaining('Back to'), findsNothing);
  });

  testWidgets('an unknown slug is the not-found page, not an empty post', (
    tester,
  ) async {
    await _pump(tester, '/blog/no-such-post');

    expect(find.byType(NotFoundPage), findsOneWidget);
  });

  testWidgets('the list carries the blog\'s own heading', (tester) async {
    await pumpAtWidth(tester, 1280, const BlogPage());

    expect(
      _inPage(find.text(AppLocale.en.buildSync().content.blog.title)),
      findsOneWidget,
    );
  });
}
