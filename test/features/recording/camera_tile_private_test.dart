import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/camera_tile.dart';

final _t = AppLocale.en.buildSync().recording.videoPanel;

/// One wide-panel tile, at the width it has beside the other on a desktop.
Future<void> _pump(WidgetTester tester, CameraTile tile) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: Center(child: SizedBox(width: 150, child: tile)),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('a spectator is told the player keeps their video private', (
    tester,
  ) async {
    await _pump(
      tester,
      const CameraTile(
        nickname: 'qwerty56',
        isConnecting: false,
        isPrivate: true,
      ),
    );

    expect(find.text(_t.keptPrivate), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    // Nothing is on its way, so nothing spins.
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a private tile opens nothing', (tester) async {
    var taps = 0;

    await _pump(
      tester,
      CameraTile(
        nickname: 'qwerty56',
        isConnecting: false,
        isPrivate: true,
        onTap: () => taps++,
      ),
    );

    await tester.tap(find.byType(CameraTile));

    expect(taps, 0);
  });
}
