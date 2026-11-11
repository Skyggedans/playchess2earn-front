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

/// The opponent rating range is the board's rule (GR-PRES-19, EG-723).
///
/// For a while it was not: the server stored the range and checked it on
/// nobody, so the form said honestly that it was a preference. The check now
/// exists — a join from outside the range is refused — and the form says so
/// where the player sets it, not only behind the info icon.
void main() {
  testWidgets('the rating range says under the slider that it is a rule', (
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

  test('the copy says who can join, and how to leave a side open', () {
    final copy =
        '${t.home.cg.opponentRatingInfo} ${t.home.cg.opponentRatingNote}'
            .toLowerCase();

    expect(copy, contains('only a player inside this range can join'));
    expect(copy, contains('anyone'));
    // What it said while the range was not enforced.
    expect(copy, isNot(contains('can still join')));
    expect(copy, isNot(contains('preference')));
  });
}
