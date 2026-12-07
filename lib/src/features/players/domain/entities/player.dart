import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/core/domain/entities/page.dart';
import 'package:playchess2earn/src/features/players/domain/enums/player_presence.dart';
import 'package:playchess2earn/src/features/players/domain/enums/players_sort.dart';

part 'player.freezed.dart';

/// One leaderboard row. [winPct] and the win/draw/loss counts are aggregated
/// over the player's finished games; [isFollowing] is the signed-in viewer's
/// follow state (false for anonymous).
@Freezed(fromJson: false, toJson: false)
abstract class Player with _$Player {
  const factory Player({
    required int id,
    required String nickname,
    required String? avatarUrl,
    required String? country,

    /// Headline rating, or the selected category's rating; null when the player
    /// has no rating in the category picked by the rating-type bar.
    required int? rating,

    /// Rating change from the player's most recent rated game (0 if none).
    required int trend,

    /// The badge to show: the account's verified playing title when it has one
    /// (GM, WIM, …), otherwise the tier its rating earns (GM/IM/FM/CM), or null
    /// below CM.
    required String? title,

    /// The Kickstarter backer badge (EG-877).
    String? backerBadgeLabel,
    String? backerBadgeIcon,

    /// Whether the row is the computer (EG-883).
    @Default(false) bool isBot,
    required DateTime? joinedAt,
    required int games,
    required int wins,
    required int draws,
    required int losses,
    required int winPct,

    /// Net over the player's staked finished games: the stake less the rake when
    /// they won, the stake when they lost, nothing on a draw. Can be negative.
    @Default(0) double earned,

    /// Mean stake over the player's staked games; null if they never staked.
    double? avgStake,

    /// Last up-to-5 finished-game results, oldest→newest: "W" / "D" / "L".
    required List<String> streak,
    required PlayerPresence presence,

    /// The board to open for a [PlayerPresence.playing] row; null otherwise.
    String? currentGameId,
    required bool isFollowing,

    /// Whether the signed-in viewer may challenge this player, per the player's
    /// challenge-privacy setting; gates the Challenge button.
    @Default(true) bool canChallenge,
  }) = _Player;
}

/// A page of the players leaderboard.
@Freezed(fromJson: false, toJson: false)
abstract class Players with _$Players {
  const factory Players({required Page<Player, PlayersSort> page}) = _Players;
}

/// Headline counts for the players header and the lobby's live strip.
///
/// [online] is exactly what the Online status filter lists for this viewer,
/// less the viewer themself — on the site and not at a board, active or idle.
/// [gamesPlaying] is the boards in progress and [lobbyOpen] the public lobby
/// games waiting for an opponent; both are null from a server that predates
/// them (EG-802), and a null count is not shown.
@Freezed(fromJson: false, toJson: false)
abstract class PlayersStats with _$PlayersStats {
  const factory PlayersStats({
    required int total,
    required int online,
    int? gamesPlaying,
    int? lobbyOpen,
  }) = _PlayersStats;
}
