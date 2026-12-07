// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_type.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_rating_band.dart';
import 'package:playchess2earn/src/features/lobby/presentation/models/lobby_row.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_cells.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_game_card.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_rating_closed.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_table.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// A 1500's open board asking for [min]…[max] around their own rating.
Game _board({int? min = -100, int? max = 100, GameType type = .public}) =>
    Game.defaults().copyWith(
      id: 'g1',
      type: type,
      creator: const User(id: 2, nickname: 'host', rating: 1500),
      opponentRatingRangeMin: min,
      opponentRatingRangeMax: max,
    );

LobbyRow _row(String id) => (
  id: id,
  name: 'host_$id',
  title: null,
  backerBadgeLabel: null,
  backerBadgeIcon: null,
  rating: 1500,
  reputation: 80,
  mode: .classic,
  tc: '3+2',
  stake: '5',
  rec: false,
  wait: 120,
  isOnline: true,
  lastSeen: null,
  mine: false,
  commission: 0,
  position: 1,
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1100, 900);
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
            child: LobbyRatingClosed(
              labels: const {'closed': '1400–1600'},
              child: child,
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

/// EG-723. The range on the create form was a wish: the board stored it and
/// nothing read it. The server now refuses a join from outside it, so the
/// lobby says which boards are not the viewer's to join instead of offering a
/// button that would be refused.
void main() {
  group('the ratings a board takes', () {
    test('are the creator\'s rating plus the two offsets, ends included', () {
      expect(ratingBandOf(_board()), (lowest: 1400, highest: 1600));
      expect(ratingBandClosedTo(_board(), viewerRating: 1400), isNull);
      expect(ratingBandClosedTo(_board(), viewerRating: 1600), isNull);
      expect(ratingBandClosedTo(_board(), viewerRating: 1399), '1400–1600');
      expect(ratingBandClosedTo(_board(), viewerRating: 1601), '1400–1600');
    });

    test('an end of the scale, or no range at all, leaves that side open', () {
      expect(ratingBandClosedTo(_board(min: -750), viewerRating: 900), isNull);
      expect(
        ratingBandClosedTo(_board(min: -750), viewerRating: 1700),
        '≤ 1600',
      );
      expect(ratingBandClosedTo(_board(max: 750), viewerRating: 1300), '1400+');
      expect(
        ratingBandClosedTo(_board(min: null, max: null), viewerRating: 3000),
        isNull,
      );
    });

    test('a guest and a challenged player are never shut out by it', () {
      // A guest has no rating to compare, and Join takes them to sign in.
      expect(ratingBandClosedTo(_board(), viewerRating: null), isNull);
      expect(
        ratingBandClosedTo(_board(type: .challenge), viewerRating: 2400),
        isNull,
      );
    });
  });

  testWidgets(
    'GR-PRES-19: a board that does not take the rating of the viewer is shown closed to them, with the range it takes',
    (tester) async {
      await _pump(
        tester,
        LobbyTable(
          rows: [_row('closed'), _row('open')],
          now: DateTime(2026, 11, 11, 12),
          flashedId: null,
          onJoin: (_) {},
          onBoost: (_) {},
          boostingId: null,
          onClearFilter: null,
        ),
      );

      // One Join, on the board that takes the viewer; the other says whom it
      // is for.
      expect(find.byType(JoinButton), findsOneWidget);
      expect(find.text('1400–1600'), findsOneWidget);
      expect(find.byType(RatingClosedPill), findsOneWidget);
    },
  );

  testWidgets('the phone card says the same', (tester) async {
    await _pump(
      tester,
      SizedBox(
        width: 380,
        child: LobbyGameCard(
          game: _row('closed'),
          now: DateTime(2026, 11, 11, 12),
          onJoin: (_) {},
          onBoost: (_) {},
          boostingId: null,
        ),
      ),
    );

    expect(find.byType(JoinButton), findsNothing);
    expect(find.text('1400–1600'), findsOneWidget);
  });
}
