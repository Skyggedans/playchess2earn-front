import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/domain/fair_play_video.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/fair_play_video_frame.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/fair_play_video_poster.dart';

/// The poster alone, [width] wide, with the launcher a test can read.
Future<void> _pump(
  WidgetTester tester, {
  required double width,
  bool isWeb = false,
  Future<void> Function(Uri uri)? openWatchPage,
}) async {
  tester.view.physicalSize = Size(width, 1200);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: FairPlayVideoPoster(
              isWeb: isWeb,
              openWatchPage: openWatchPage ?? (_) async {},
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  final t = AppLocale.en.buildSync().user.fairPlayPage.video;
  final playLabel = t.play(duration: '3:59');

  group('the explainer video (EG-887)', () {
    test('points at the nocookie embed, the watch page and its thumbnail', () {
      expect(FairPlayVideo.id, 'pwswQLXS2a8');
      expect(
        FairPlayVideo.title,
        'How PlayInChess Works: Fair Play, Anti-Cheat & Payments',
      );
      expect(
        FairPlayVideo.watchUrl,
        'https://www.youtube.com/watch?v=pwswQLXS2a8',
      );
      expect(
        FairPlayVideo.thumbnailUrl,
        'https://i.ytimg.com/vi/pwswQLXS2a8/maxresdefault.jpg',
      );
      expect(
        FairPlayVideo.embedUrl,
        'https://www.youtube-nocookie.com/embed/pwswQLXS2a8',
      );
      expect(
        FairPlayVideo.autoplayEmbedUrl,
        'https://www.youtube-nocookie.com/embed/pwswQLXS2a8?autoplay=1',
      );
      expect(FairPlayVideo.duration, '3:59');
      expect(playLabel, 'Play video · 3:59');
    });

    testWidgets('shows a 16:9 poster labelled with the running time and the '
        'title under it, and no player before the tap', (tester) async {
      await _pump(tester, width: 375);

      final poster = find.byKey(E2eKeys.fairPlayVideoPoster);

      expect(poster, findsOneWidget);
      expect(
        find.descendant(of: poster, matching: find.text(playLabel)),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel(playLabel), findsOneWidget);
      expect(find.text(FairPlayVideo.title), findsOneWidget);
      expect(find.text(t.caption), findsOneWidget);
      // Nothing of YouTube's player is built until the visitor asks for it.
      expect(find.byType(FairPlayVideoFrame), findsNothing);
      expect(find.byType(HtmlElementView), findsNothing);
      expect(find.byType(PlatformViewLink), findsNothing);

      final size = tester.getSize(poster);

      expect(size.width, 375);
      expect(size.height, closeTo(375 * 9 / 16, 0.5));
      expect(
        tester.getTopLeft(find.text(FairPlayVideo.title)).dy,
        greaterThanOrEqualTo(tester.getBottomLeft(poster).dy),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('fills a 1440 window at 16:9 without overflowing', (
      tester,
    ) async {
      await _pump(tester, width: 1440);

      final size = tester.getSize(find.byKey(E2eKeys.fairPlayVideoPoster));

      expect(size.width, 1440);
      expect(size.height, closeTo(1440 * 9 / 16, 0.5));
      expect(tester.takeException(), isNull);
    });

    testWidgets('off the web a tap opens the watch page and builds no player', (
      tester,
    ) async {
      final opened = <Uri>[];

      await _pump(
        tester,
        width: 375,
        openWatchPage: (uri) async => opened.add(uri),
      );

      await tester.tap(find.byKey(E2eKeys.fairPlayVideoPoster));
      await tester.pump();

      expect(opened, [Uri.parse(FairPlayVideo.watchUrl)]);
      expect(find.byType(FairPlayVideoFrame), findsNothing);
      expect(find.byType(HtmlElementView), findsNothing);
      expect(find.byType(PlatformViewLink), findsNothing);
      expect(find.byKey(E2eKeys.fairPlayVideoPoster), findsOneWidget);
    });

    testWidgets('on the web a tap swaps the poster for the autoplaying '
        'nocookie player, in the same 16:9 box', (tester) async {
      final opened = <Uri>[];

      await _pump(
        tester,
        width: 375,
        isWeb: true,
        openWatchPage: (uri) async => opened.add(uri),
      );

      await tester.tap(find.byKey(E2eKeys.fairPlayVideoPoster));
      await tester.pump();

      final frame = find.byType(FairPlayVideoFrame);

      expect(frame, findsOneWidget);
      expect(
        tester.widget<FairPlayVideoFrame>(frame).src,
        FairPlayVideo.autoplayEmbedUrl,
      );
      expect(find.byKey(E2eKeys.fairPlayVideoPoster), findsNothing);
      expect(find.text(FairPlayVideo.title), findsOneWidget);
      expect(opened, isEmpty);

      final box = find.byKey(E2eKeys.fairPlayVideoPlayer);

      expect(tester.getSize(box).width, 375);
      expect(tester.getSize(box).height, closeTo(375 * 9 / 16, 0.5));
    });
  });
}
