import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/game/application/game_layout_controller.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/compact_game_layout.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/recording/application/peer_voice.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/follow.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/follows.dart';

import '../../../support/quiet_coach.dart';
import '../../recording/support/fake_peer_signal_channel.dart';

/// The game page with both seats taken, for the compact-tier tests: the player
/// plates, camera tiles and head-to-head chip only exist once there are
/// players, which the layout test's bare lobby never has.
///
/// Widths here are logical — the page is pumped without `GlobalUiScale`, like
/// `game_page_layout_test` — so 390 is a phone and 1000 a tablet.
const harnessGameId = 'g1';

const harnessWhite = User(id: 1, nickname: 'you', rating: 1600);
const harnessBlack = User(id: 2, nickname: 'qwerty56', rating: 1650);

const harnessStartFen =
    'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

/// The game feed without a socket behind it.
class StubGameStateFeed extends GameStateFeed {
  StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

/// The game feed fed from [_states], for a test that plays a move into the
/// page after it opened.
class StreamedGameStateFeed extends GameStateFeed {
  StreamedGameStateFeed(this._states);

  final Stream<GameState> _states;

  @override
  Stream<GameState> build(String gameId) => _states;
}

class _StubGameAnalysisFeed extends GameAnalysisFeed {
  _StubGameAnalysisFeed([this._analysis]);

  final GameAnalysis? _analysis;

  @override
  Stream<GameAnalysis> build(String gameId, int round) => switch (_analysis) {
    final analysis? => Stream.value(analysis),
    null => const Stream.empty(),
  };
}

class _StubSpectatorsFeed extends SpectatorsFeed {
  @override
  Stream<GameAudience> build(String gameId) =>
      Stream.value(const GameAudience());
}

/// A device that chose [_layout] before the page opened.
class ChosenLayout extends GameLayoutController {
  ChosenLayout(this._layout);

  final CompactGameLayout _layout;

  @override
  CompactGameLayout build() => _layout;
}

/// The players in the header rather than around the board, for the tests
/// about the header's own seating.
final stackedLayout = gameLayoutControllerProvider.overrideWith(
  () => ChosenLayout(.stacked),
);

/// The shared LiveKit room, minus the network.
class FakeRecordingRoom extends RecordingRoom {
  FakeRecordingRoom(this._room, {this._isConnecting = false, this._error});

  final Room _room;
  final bool _isConnecting;
  final RecordingRoomError? _error;

  int connectRequests = 0;

  @override
  RecordingRoomState build(String gameId) => RecordingRoomState(
    room: _room,
    isConnecting: _isConnecting,
    error: _error,
  );

  @override
  Future<void> connect({required bool isSpectator}) async {
    connectRequests++;
  }
}

/// A [Room] built outside the test's fake clock: its engine arms a periodic
/// timer at construction, which a fake clock would report as still pending.
Future<Room> roomOutsideFakeClock(WidgetTester tester) async {
  late final Room room;

  await tester.runAsync(() async => room = Room());

  return room;
}

/// A game between [harnessWhite] and [harnessBlack], seen by the white player
/// unless [ownSide] or [isSpectator] say otherwise — a public board unless
/// [type] says it is an arena pairing or a challenge.
GameState harnessGame({
  bool isRecordable = true,
  GameType type = .public,
  GameStatus status = .inProgress,
  bool isSpectator = false,
  GameSide? ownSide = .white,
  GameSide currentSide = .white,
  GameVariant variant = .classic,
  String fen = harnessStartFen,
  bool isRematchOffered = false,
  String? offerNickname,
  IList<Move> history = const IListConst([]),
  int fullMoves = 0,
}) => GameState(
  id: harnessGameId,
  receivedAt: DateTime.now(),
  timersUpdatedAt: DateTime.now(),
  ownSide: ownSide,
  currentSide: currentSide,
  whitePlayerNickname: harnessWhite.nickname,
  blackPlayerNickname: harnessBlack.nickname,
  whitePlayerTime: const Duration(minutes: 5),
  blackPlayerTime: const Duration(minutes: 5),
  status: status,
  isSpectator: isSpectator,
  fen: fen,
  rematchOffered: isRematchOffered,
  offerNickname: offerNickname,
  history: history,
  fullMoves: fullMoves,
  lobbyGame: Game.defaults().copyWith(
    id: harnessGameId,
    timeLimit: .limited,
    time: const Duration(minutes: 5),
    type: type,
    recordable: isRecordable,
    variant: variant,
    bet: Money.fromNum(10, isoCode: 'USDT'),
    whitePlayer: harnessWhite,
    blackPlayer: harnessBlack,
  ),
);

/// Pumps the whole game page over [state] at a logical [width], with
/// [presence] as the last presence frame — both players online and no capture
/// deadline unless it says otherwise.
///
/// A recordable game mounts camera tiles, and those reach for the LiveKit room:
/// pass [room] (see [roomOutsideFakeClock]) for any recordable [state].
/// A tablet, as a width for [pumpGamePage].
///
/// This harness pumps a **logical** width: it sets the view directly, and the
/// app's `GlobalUiScale` is not in the tree, so the number is the space the
/// page lays out in rather than a window — the real device it stands for is
/// 1.2x it, about an 1080.
///
/// It sits inside the band between `Breakpoints.phone` and `Breakpoints.wide`,
/// where the page gives the board one side column instead of three. The 1000
/// these suites used fell out of that band when the ladder was divided by the
/// zoom (EG-632): a logical 1000 is a desktop now, and every "a tablet" test
/// was quietly asserting the desktop layout.
const double tabletWidth = 900;

Future<void> pumpGamePage(
  WidgetTester tester, {
  required double width,
  required GameState state,
  double height = 1400,
  GamePresence presence = const GamePresence(gameId: harnessGameId),
  Room? room,
  RecordingRoom Function()? recordingRoom,

  /// The series behind [state], for a page that reads its rounds. Empty is a
  /// game that is not part of one, which is what most of these tests are.
  List<GameRound> rounds = const [],
  List<Override> overrides = const [],

  /// The engine's analysis of the round on the board, for a finished game's
  /// review; none ever arrives when null.
  GameAnalysis? analysis,

  /// The `?tab=` a link carried, for the phone's opening section.
  String? tab,

  /// Whether [width] is a **window** width, laid out under the app's
  /// `GlobalUiScale` as the browser lays it out — so 1140 is the laptop
  /// window a person reports rather than a logical tablet. Off by default:
  /// the suites written against logical widths keep their numbers.
  bool isScaled = false,

  /// The frames after [state], for a page that sees the game go on: when
  /// given, the feed opens with [state] and then follows it.
  Stream<GameState>? states,
}) async {
  tester.view.physicalSize = Size(width, height);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final roomFactory =
      recordingRoom ?? (room == null ? null : () => FakeRecordingRoom(room));

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        ...quietCoachOverrides(harnessGameId),
        gameStateFeedProvider(harnessGameId).overrideWith(
          () => states == null
              ? StubGameStateFeed(state)
              : StreamedGameStateFeed(
                  Stream.multi((sink) {
                    sink.add(state);
                    states.listen(sink.add);
                  }),
                ),
        ),
        gamePresenceFeedProvider(
          harnessGameId,
        ).overrideWith((ref) => Stream.value(presence)),
        spectatorsFeedProvider(
          harnessGameId,
        ).overrideWith(_StubSpectatorsFeed.new),
        gameRoundsProvider(harnessGameId).overrideWith((ref) async => rounds),
        gameAnalysisFeedProvider(
          harnessGameId,
          0,
        ).overrideWith(() => _StubGameAnalysisFeed(analysis)),
        for (final id in [harnessWhite.id, harnessBlack.id])
          followCountsProvider(id).overrideWith(
            (ref) async => const FollowCounts(followers: 0, following: 0),
          ),
        if (roomFactory != null)
          recordingRoomProvider(harnessGameId).overrideWith(roomFactory),
        // The data channel each player's "muted you" line listens on.
        for (final nickname in [harnessWhite.nickname, harnessBlack.nickname])
          peerSignalChannelProvider(
            harnessGameId,
            nickname,
          ).overrideWithValue(FakePeerSignalChannel()),
        ...overrides,
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          builder: isScaled
              ? (context, shell) => GlobalUiScale(child: shell)
              : null,
          home: Scaffold(
            body: GamePage(gameId: harnessGameId, tab: tab),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

/// Re-lays the page out at a new [width] without rebuilding its scope, as a
/// browser window being resized would.
Future<void> resizeTo(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, tester.view.physicalSize.height);

  await tester.pump(const Duration(milliseconds: 100));
}
