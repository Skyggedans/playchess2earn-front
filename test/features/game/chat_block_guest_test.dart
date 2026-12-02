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
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/chat_block.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _gameId = 'g1';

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

/// The game's chat card as a spectator sees it, signed in as [viewer] or, when
/// null, not signed in at all.
Future<void> _pump(WidgetTester tester, {User? viewer}) async {
  final gameState = GameState(
    id: _gameId,
    receivedAt: DateTime.now(),
    isSpectator: true,
    whitePlayerNickname: 'qwerty56',
    blackPlayerNickname: 'winged004',
  );

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        currentUserProvider.overrideWith((ref) async => viewer),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState)),
        chatControllerProvider(
          const ChatRoom.spectators(_gameId),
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
  final signIn = t.chat.disabled.signIn;

  // A guest may watch, and read the spectators' room, but cannot post to it:
  // an input that fails on send is worse than a line saying why it is shut —
  // the Watch hub's featured chat says the same.
  testWidgets('a guest spectator is asked to sign in instead of a live input', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text(signIn), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a signed-in spectator gets the input, with no sign-in line', (
    tester,
  ) async {
    await _pump(tester, viewer: const User(id: 3, nickname: 'kibitzer'));

    expect(find.text(signIn), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });
}
