import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/matchmaking/domain/entities/matchmaking.dart';

abstract interface class MatchmakingRepository {
  /// The caller's current pre-game state — the reconnect and reload path.
  Future<MatchmakingState> current();

  /// Enters the queue on the terms of [draft], the create-game form's game.
  /// Returns a pairing straight away when someone was already waiting.
  ///
  /// [screenCapable] is the searcher's declaration for a recorded search —
  /// whether this browser can share a whole screen. Null declares nothing.
  Future<MatchmakingState> startSearch(Game draft, {bool? screenCapable});

  /// Leaves the queue, or withdraws from an offer that is on the table.
  Future<MatchmakingState> cancelSearch();

  /// Confirms the stake for [pairingId]. This is where the escrow is taken.
  Future<MatchmakingState> accept(String pairingId);

  /// Turns down [pairingId]; both players go back to searching.
  Future<MatchmakingState> decline(String pairingId);
}

/// Split from [MatchmakingRepository] so a websocket reconnect rebuilds only
/// the realtime half — the same division the lobby makes.
abstract interface class MatchmakingUpdatesRepository {
  /// States pushed because the *other* player acted.
  Stream<MatchmakingState> watchState(int userId);
}
