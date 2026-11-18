import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/data/mappers/spectator_mapper.dart';
import 'package:playchess2earn/src/features/game/data/models/spectator.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/spectators_block.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

final _l10n = AppLocale.en.buildSync().game.spectators;

class _StubSpectatorsFeed extends SpectatorsFeed {
  _StubSpectatorsFeed(this._audience);

  final GameAudience _audience;

  @override
  Stream<GameAudience> build(String gameId) => Stream.value(_audience);
}

Future<void> _pumpPanel(WidgetTester tester, GameAudience audience) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        spectatorsFeedProvider(
          'g1',
        ).overrideWith(() => _StubSpectatorsFeed(audience)),
        currentUserProvider.overrideWith((ref) async => null),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: SpectatorsBlock(gameId: 'g1')),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  group('the audience frame', () {
    test('reads the envelope, guests and all', () {
      final audience = GameAudienceModel.fromAny({
        'vw': 12,
        'sp': [
          {'id': 2, 'n': 'qwerty56', 'ra': 1269},
        ],
      });

      // The whole point: nine of these twelve have no account, and the named
      // list structurally cannot hold them.
      expect(audience.viewers, 12);
      expect(audience.spectators, hasLength(1));
    });

    test('reads the bare list an older server sends', () {
      // The two halves deploy separately, so the client has to survive a server
      // that has not been updated yet.
      final audience = GameAudienceModel.fromAny([
        {'id': 2, 'n': 'qwerty56', 'ra': 1269},
        {'id': 3, 'n': 'winged004', 'ra': 1486},
      ]);

      // It counted nobody it could not name, so the list's own length is the
      // closest honest answer available from it.
      expect(audience.viewers, 2);
      expect(audience.spectators, hasLength(2));
    });

    test('an empty board is empty rather than absent', () {
      expect(GameAudienceModel.fromAny(const <dynamic>[]).viewers, 0);
      expect(GameAudienceModel.fromAny({'vw': 0}).spectators, isEmpty);
    });

    test('the entity carries both numbers across the mapper', () {
      final audience = gameAudienceModelToEntity(
        GameAudienceModel.fromAny({
          'vw': 7,
          'sp': [
            {'id': 2, 'n': 'qwerty56', 'ra': 1269},
          ],
        }),
      );

      expect(audience.viewers, 7);
      expect(audience.spectators.single.nickname, 'qwerty56');
    });

    test('each spectator carries his title across the mapper, and an older '
        'server that sends none leaves it empty', () {
      final audience = gameAudienceModelToEntity(
        GameAudienceModel.fromAny({
          'vw': 2,
          'sp': [
            {'id': 2, 'n': 'qwerty56', 'ra': 2350, 't': 'IM'},
            {'id': 3, 'n': 'winged004', 'ra': 1486},
          ],
        }),
      );

      expect(audience.spectators.map((s) => s.title), ['IM', null]);
    });
  });

  group('the spectators panel', () {
    testWidgets('an audience of guests is not reported as no audience', (
      tester,
    ) async {
      // The count includes guests and the named list structurally cannot, so
      // "3 watching" over "nobody is watching" is a contradiction the panel has
      // to resolve out loud rather than leave on screen.
      await _pumpPanel(tester, const GameAudience(viewers: 3));

      expect(find.text(_l10n.guestsOnly), findsOneWidget);
      expect(find.text(_l10n.empty), findsNothing);
    });

    testWidgets('an empty board still says nobody is watching', (tester) async {
      await _pumpPanel(tester, const GameAudience());

      expect(find.text(_l10n.empty), findsOneWidget);
      expect(find.text(_l10n.guestsOnly), findsNothing);
    });

    testWidgets('each spectator row leads with their avatar, and somebody '
        'with no picture gets the piece their name picks', (tester) async {
      await _pumpPanel(
        tester,
        const GameAudience(
          viewers: 2,
          spectators: IListConst([
            Spectator(userId: 2, nickname: 'qwerty56', rating: 1269),
            Spectator(userId: 3, nickname: 'kingslayer_x', rating: 1510),
          ]),
        ),
      );

      expect(find.byType(UserAvatar), findsNWidgets(2));
      // Neither has a picture, so neither falls back to the one shared mark.
      expect(find.byType(TileAvatar), findsNWidgets(2));

      final avatar = tester.getSize(find.byType(UserAvatar).first);

      expect(avatar.width, greaterThanOrEqualTo(20));
      expect(avatar.height, greaterThanOrEqualTo(20));
    });

    testWidgets('a titled spectator wears the same badge as everywhere else, '
        'and an untitled one wears none', (tester) async {
      await _pumpPanel(
        tester,
        const GameAudience(
          viewers: 2,
          spectators: IListConst([
            Spectator(
              userId: 2,
              nickname: 'qwerty56',
              rating: 2350,
              title: 'IM',
            ),
            Spectator(userId: 3, nickname: 'kingslayer_x', rating: 1510),
          ]),
        ),
      );

      final badge = find.byType(TitleBadge);

      expect(badge, findsOneWidget);
      expect(
        find.descendant(of: badge, matching: find.text('IM')),
        findsOneWidget,
      );

      final size = tester.getSize(badge);

      expect(size.width, greaterThan(10));
      expect(size.height, greaterThan(8));
    });
  });
}
