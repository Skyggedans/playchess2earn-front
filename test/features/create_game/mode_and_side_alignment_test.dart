import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

/// The game type box and the side box stand in one row and are one height.
///
/// Each was sized to its own content — a two-line variant name against three
/// discs — so the side box ended a few pixels above the type box and the row
/// read as broken (seen on the stand, 2026-11-11).
void main() {
  testWidgets('the game type and the side boxes share a top and a bottom', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: 386,
                child: ModeAndSideSection(
                  game: Game.smartDefaults(),
                  onGameUpdated: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final type = tester.getRect(find.byType(GameVariantSelect));
    final side = tester.getRect(find.byKey(const ValueKey('create-game-side')));

    expect(side.top, type.top);
    expect(side.bottom, type.bottom);
  });
}
