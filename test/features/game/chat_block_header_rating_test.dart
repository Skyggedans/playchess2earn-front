import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/chat_block.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

const _gameId = 'g1';

const _me = User(id: 1, nickname: 'winged004', rating: 1500);

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

class _EmptyRoomController extends ChatController {
  @override
  Stream<IList<ChatMessage>> build(ChatRoom room) =>
      Stream.value(const IListConst([]));
}

Future<void> _pump(WidgetTester tester, {User? seat}) async {
  final gameState = GameState(
    id: _gameId,
    receivedAt: DateTime.now(),
    ownSide: .black,
    isSpectator: false,
    whitePlayerNickname: 'qwerty56',
    blackPlayerNickname: _me.nickname,
    lobbyGame: Game.defaults().copyWith(
      whitePlayer: const User(id: 2, nickname: 'qwerty56', rating: 1269),
      blackPlayer: seat,
    ),
  );

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        currentUserProvider.overrideWith((ref) async => _me),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState)),
        chatControllerProvider(
          const ChatRoom.game(_gameId),
        ).overrideWith(_EmptyRoomController.new),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: ChatBlock(gameId: _gameId)),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  // The mockup's chat head reads "avatar · winged004 · 1163": the player's
  // rating in the category being played, from their seat (EG-749).
  testWidgets('the game chat head shows the player rating from their seat', (
    tester,
  ) async {
    await _pump(
      tester,
      seat: const User(id: 1, nickname: 'winged004', rating: 1163),
    );

    expect(find.widgetWithText(UserRating, '1163'), findsOneWidget);
    expect(find.text('1269'), findsNothing);
  });

  testWidgets('without a seated rating it falls back to the account rating', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.widgetWithText(UserRating, '1500'), findsOneWidget);
  });
}
