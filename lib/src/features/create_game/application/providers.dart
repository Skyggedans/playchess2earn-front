import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/create_game/domain/fair_play_default.dart';
import 'package:playchess2earn/src/features/create_game/domain/usecases/create_challenge_game_use_case.dart';
import 'package:playchess2earn/src/features/create_game/domain/usecases/create_public_game_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/lobby/integration/lobby_adapter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// Binds the use case's persistence port to the lobby's integration adapter
/// (game creation is a lobby operation — the created game enters its waiting
/// list).
@riverpod
CreatePublicGameUseCase createPublicGameUseCase(Ref ref) {
  return CreatePublicGameUseCase(
    createGame: (game, {screenCapable}) =>
        createLobbyGame(ref, game, screenCapable: screenCapable),
  );
}

/// Binds the challenge use case to the same lobby persistence port; the
/// backend routes a challenge-typed game to the challenged player instead of
/// the public lobby.
@riverpod
CreateChallengeGameUseCase createChallengeGameUseCase(Ref ref) {
  return CreateChallengeGameUseCase(
    createGame: (game, {screenCapable}) =>
        createLobbyGame(ref, game, screenCapable: screenCapable),
  );
}

/// Presentation-facing facade over the create-game use cases.
@riverpod
class CreateGameController extends _$CreateGameController {
  @override
  void build() {}

  /// Creates a public game from [game] and returns the created entity.
  ///
  /// [screenCapable] is the creator's declaration for a recorded game; null
  /// for an unrecorded one.
  Future<Game> create(Game game, {bool? screenCapable}) {
    return ref.read(createPublicGameUseCaseProvider)(
      game,
      screenCapable: screenCapable,
    );
  }

  /// Creates a challenge to [nickname] from [game] and returns the created
  /// entity. [screenCapable] is declared as in [create].
  Future<Game> createChallenge(
    Game game, {
    required String nickname,
    bool? screenCapable,
  }) {
    return ref.read(createChallengeGameUseCaseProvider)(
      game,
      nickname: nickname,
      screenCapable: screenCapable,
    );
  }
}

/// Whether the create-game form shows all of its sections. Collapsed, the form
/// keeps only its summary line and the start button. Kept alive so the choice
/// survives leaving the home page and coming back; it is deliberately not
/// persisted — a reload starts expanded again.
@Riverpod(keepAlive: true)
class CreateGameFormExpanded extends _$CreateGameFormExpanded {
  @override
  bool build() => true;

  void toggle() {
    state = !state;
  }
}

/// The in-progress [Game] the create-game form edits before submission. Kept
/// alive so the draft survives navigation and rebuilds.
@Riverpod(keepAlive: true)
class NewGameDraft extends _$NewGameDraft {
  @override
  Game build() => _seed();

  /// Stores [game], with Full turned on as a stake is set and off as it is
  /// taken back to zero (see [withFairPlayDefault]).
  void update(Game game) {
    state = withFairPlayDefault(state, game);
  }

  /// Takes another game's [terms] whole, to look for one like it. Nothing is
  /// defaulted: no stake is being edited, so the game's own recording choice
  /// stands even when the stake differs from the draft it replaces.
  void replace(Game terms) {
    state = terms;
  }

  void reset() {
    state = _seed();
  }

  /// A fresh draft.
  ///
  /// `smartDefaults()` opens at a $10 stake. In a region that may not play for
  /// money that is an offer we cannot honour, so the draft starts free instead.
  /// Seeded HERE rather than clamped in the form because this is the only place
  /// a draft is created — and everything downstream already degrades correctly
  /// at a zero stake: the insufficient-funds notice cannot fire and the payout
  /// maths hides itself.
  ///
  /// Fair play opens on Full when the draft is staked and on Off when it is
  /// free, the same default [update] applies as the stake crosses zero.
  Game _seed() {
    final draft = Game.smartDefaults();
    final bet = ref.read(isRealMoneyAllowedProvider)
        ? draft.bet
        : Money.fromNum(0, isoCode: 'USDT');

    return draft.copyWith(bet: bet, recordable: !bet.isZero);
  }
}
