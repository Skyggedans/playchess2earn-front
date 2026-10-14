import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/games_tab.dart';

import 'profile_fixtures.dart';

const int _userId = 7;

ProfileGame _plain() => profileGameFixture(playedAt: DateTime(2026, 6, 12));

/// A game lost to a confirmed cheat, put right by a Tribunal.
ProfileGame _refunded() =>
    profileGameFixture(
      id: 'g-4087',
      opponent: 'winged004',
      winnerSide: .black,
      playedAt: DateTime(2026, 6, 11),
    ).copyWith(
      fairPlayRefund: 10.5,
      fairPlayCaseId: 1531,
      fairPlayRefundPaidAt: DateTime(2026, 6, 16, 9, 12),
    );

Future<void> _pump(
  WidgetTester tester, {
  required List<ProfileGame> games,
  bool isOwn = true,
}) async {
  await tester.binding.setSurfaceSize(const Size(1500, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        profileGamesProvider(
          _userId,
        ).overrideWith((ref) => Future.value(games)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: GamesTab(
                user: profileUserFixture(),
                userId: _userId,
                isOwn: isOwn,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  /// What happens when cheating is confirmed, said once next to the history it
  /// happened in — the mockup's rail for the player a cheat beat.
  testWidgets('a history with a refund explains what was put right', (
    tester,
  ) async {
    await _pump(tester, games: [_plain(), _refunded()]);

    expect(find.text('When cheating is confirmed'), findsOneWidget);
    expect(find.textContaining('come back automatically'), findsOneWidget);
    expect(find.textContaining('is restored'), findsOneWidget);
    expect(find.textContaining('Tribunal archive'), findsOneWidget);
    // Disputes are filed from a game's result screen, so that is where the
    // last line sends the reader.
    expect(find.textContaining('result screen'), findsOneWidget);
  });

  testWidgets('an ordinary history says nothing about cheating', (
    tester,
  ) async {
    await _pump(tester, games: [_plain()]);

    expect(find.text('When cheating is confirmed'), findsNothing);
  });

  /// Somebody else's refund is theirs to be told about.
  testWidgets("another player's history says nothing either", (tester) async {
    await _pump(tester, games: [_refunded()], isOwn: false);

    expect(find.text('When cheating is confirmed'), findsNothing);
  });
}
