import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/mini_tile_view.dart';

final _t = AppLocale.en.buildSync().recording.videoPanel;

Future<void> _pump(WidgetTester tester, MiniTileView tile) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        home: Scaffold(body: Center(child: tile)),
      ),
    ),
  );
}

/// The tile's own frame — the outermost decorated box under the view.
BoxDecoration _frame(WidgetTester tester) =>
    tester
            .widget<Container>(
              find
                  .descendant(
                    of: find.byType(MiniTileView),
                    matching: find.byType(Container),
                  )
                  .first,
            )
            .decoration!
        as BoxDecoration;

Color? _iconColor(WidgetTester tester, IconData icon) =>
    tester.widget<Icon>(find.byIcon(icon)).color;

void main() {
  testWidgets('camera off is a red crossed eye that does not open anything', (
    tester,
  ) async {
    var taps = 0;

    await _pump(
      tester,
      MiniTileView(
        state: .cameraOff,
        name: 'qwerty56',
        size: 44,
        onTap: () => taps++,
      ),
    );

    expect(_iconColor(tester, Icons.visibility_off_outlined), Palette.red);
    expect(
      (_frame(tester).border! as Border).top.color,
      Palette.red.withValues(alpha: 0.4),
    );

    await tester.tap(find.byType(MiniTileView));

    expect(taps, 0);
  });

  testWidgets('a feed this viewer hid comes back when tapped', (tester) async {
    var shows = 0;

    await _pump(
      tester,
      MiniTileView(
        state: .hiddenByMe,
        name: 'qwerty56',
        size: 44,
        onShow: () => shows++,
      ),
    );

    expect(_iconColor(tester, Icons.visibility_off_outlined), Palette.inkFaint);

    await tester.tap(find.byType(MiniTileView));

    expect(shows, 1);
  });

  testWidgets('a room that could not be joined shows initials, not a spinner', (
    tester,
  ) async {
    await _pump(
      tester,
      const MiniTileView(state: .unavailable, name: 'qwerty56', size: 44),
    );

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('Q'), findsOneWidget);
  });

  testWidgets('connecting spins', (tester) async {
    await _pump(
      tester,
      const MiniTileView(state: .connecting, name: 'qwerty56', size: 44),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('a live tile carries a red badge when the microphone is off', (
    tester,
  ) async {
    await _pump(
      tester,
      const MiniTileView(
        state: .live,
        name: 'qwerty56',
        size: 44,
        isMicOn: false,
        video: SizedBox.expand(),
      ),
    );

    expect(find.byIcon(Icons.mic_off), findsOneWidget);
    expect(find.byIcon(Icons.mic), findsNothing);
  });

  testWidgets('a live tile with the microphone on says so', (tester) async {
    await _pump(
      tester,
      const MiniTileView(
        state: .live,
        name: 'qwerty56',
        size: 44,
        isMicOn: true,
        video: SizedBox.expand(),
      ),
    );

    expect(find.byIcon(Icons.mic), findsOneWidget);
  });

  testWidgets('a speaking player gets the green ring', (tester) async {
    await _pump(
      tester,
      const MiniTileView(
        state: .live,
        name: 'qwerty56',
        size: 44,
        isMicOn: true,
        isSpeaking: true,
        video: SizedBox.expand(),
      ),
    );

    final shadows = _frame(tester).boxShadow ?? const [];

    expect(shadows.map((shadow) => shadow.color), contains(Palette.green));
  });

  testWidgets('a quiet player gets no ring', (tester) async {
    await _pump(
      tester,
      const MiniTileView(
        state: .live,
        name: 'qwerty56',
        size: 44,
        isMicOn: true,
        video: SizedBox.expand(),
      ),
    );

    expect(_frame(tester).boxShadow, isNull);
  });

  testWidgets('a live tile opens on a tap', (tester) async {
    var taps = 0;

    await _pump(
      tester,
      MiniTileView(
        state: .live,
        name: 'qwerty56',
        size: 44,
        video: const SizedBox.expand(),
        onTap: () => taps++,
      ),
    );

    await tester.tap(find.byType(MiniTileView));

    expect(taps, 1);
  });

  testWidgets('a private tile says why and opens nothing', (tester) async {
    var taps = 0;

    await _pump(
      tester,
      MiniTileView(
        state: .keptPrivate,
        name: 'qwerty56',
        size: 44,
        onTap: () => taps++,
      ),
    );

    expect(find.byTooltip(_t.keptPrivate), findsOneWidget);
    expect(_iconColor(tester, Icons.lock_outline), Palette.inkFaint);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.tap(find.byType(MiniTileView));

    expect(taps, 0);
  });
}
