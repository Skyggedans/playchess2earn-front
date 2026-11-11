import 'package:money2/money2.dart';
import 'package:playchess2earn/src/core/network/converters.dart';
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
  /// Whether this draft's Off or Full is somebody's choice rather than the
  /// default, which from then on no longer follows the stake.
  bool _isFairPlayChosen = false;

  /// Whether the player has edited this draft. Until they have, the stake is
  /// still the default, which [fitBalance] may lower.
  bool _isEdited = false;

  @override
  Game build() => _seed();

  /// Stores [game]. Until fair play has been chosen, Full is turned on as a
  /// stake is set and off as it is taken back to zero (see
  /// [withFairPlayDefault]); once it has, the choice stands.
  void update(Game game) {
    _isEdited = true;
    state = _isFairPlayChosen ? game : withFairPlayDefault(state, game);
  }

  /// Stores [game] with the creator's own Off or Full, which no stake edit
  /// undoes from here on. It has to be that strong: the stake field writes zero
  /// the moment it is erased, so an amount typed again from scratch crosses
  /// zero twice, and following the stake would turn Off into Full without a
  /// tap.
  void chooseFairPlay(Game game) {
    _isEdited = true;
    _isFairPlayChosen = true;
    state = game;
  }

  /// Takes another game's [terms] whole, to look for one like it. Nothing is
  /// defaulted: the game's own recording choice stands, even when the stake
  /// differs from the draft it replaces and as the stake is edited later, just
  /// as one tapped in the form does.
  void replace(Game terms) {
    _isEdited = true;
    _isFairPlayChosen = true;
    state = terms;
  }

  void reset() {
    state = _seed();
  }

  /// Makes this a free game, as asked for by name: the onboarding's "Play a
  /// free game" and anything else that promises one. Recording follows the
  /// stake to Off unless the creator already chose.
  void playFree() => update(state.copyWith(bet: _free));

  /// Opens the form free when [balance] cannot cover the default stake.
  ///
  /// A newcomer's wallet is empty, and a form staked at 10 showed them one
  /// action, "Add funds", with the free game hidden behind a zero they had to
  /// think of typing (EG-720). Only the default gives way: a stake the player
  /// set stays, and the shortfall notice says what it lacks.
  void fitBalance(double balance) {
    if (_isEdited || moneyToDouble(state.bet) <= balance) return;

    state = withFairPlayDefault(state, state.copyWith(bet: _free));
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
  /// free, the same default [update] applies as the stake crosses zero, and it
  /// is nobody's choice yet.
  Game _seed() {
    _isFairPlayChosen = false;
    _isEdited = false;

    final draft = Game.smartDefaults();
    final bet = ref.read(isRealMoneyAllowedProvider) ? draft.bet : _free;

    return draft.copyWith(bet: bet, recordable: !bet.isZero);
  }
}

final _free = Money.fromNum(0, isoCode: 'USDT');
