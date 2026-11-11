import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// The opponent rating band is a wish, not a gate (EG-723).
///
/// The server stores the band and checks it on nobody: a 1500 player joined a
/// game limited to 950–1450. The form said "Only players inside this band can
/// join", which was not true. Until the check exists the form says what the
/// band is — a preference — where the player sets it, not only behind the
/// info icon.
void main() {
  testWidgets('the rating band says under the slider that it is a preference', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          currentUserProvider.overrideWith(
            (ref) async => const User(id: 7, nickname: 'winged004'),
          ),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Scaffold(
              body: SizedBox(
                width: 460,
                child: OpponentRatingSection(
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

    expect(find.text(t.home.cg.opponentRatingNote), findsOneWidget);
  });

  test('nothing about the band promises that only its players can join', () {
    final copy =
        '${t.home.cg.opponentRatingInfo} ${t.home.cg.opponentRatingNote}'
            .toLowerCase();

    expect(copy, isNot(contains('only players')));
    expect(copy, contains('can still join'));
  });
}
