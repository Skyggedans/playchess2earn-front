import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';

/// What the profile header reads, built once from a real [User] plus the
/// figures the header fetches for itself.
///
/// Every value that can be absent is nullable, and there is deliberately no
/// `copyWith`. The `??`-based one this replaces could not tell "not supplied"
/// from "unchanged", so it quietly backfilled a fixture persona's numbers into
/// every field an in-flight request had not answered yet — and `AsyncValue.value`
/// is null for BOTH loading and error, so a failed request and a cold start
/// rendered the same confident 4,101 games. A null here arrives at the widget as
/// a null and is drawn as an em dash.
class ProfileUser {
  const ProfileUser({
    required this.name,
    required this.title,
    required this.country,
    required this.member,
    required this.active,
    required this.isOnline,
    required this.rating,
    required this.reputation,
    required this.reputationBand,
    required this.games,
    required this.timePlayed,
    required this.completed,
    required this.earned,
    required this.followers,
  });

  /// Always known — it is the reason the page exists.
  final String name;

  /// An empty string hides its own badge or segment. These are not unknowns;
  /// they are "this player has not got one".
  final String title;
  final String country;
  final String member;
  final String active;

  final bool isOnline;
  final int? rating;
  final int? reputation;

  /// The band the server derived from [reputation]. Null while the profile
  /// has no reputation to show, or when this build has no name for the band
  /// the server sent — either way the chip is not drawn, rather than drawn
  /// in a colour picked by guessing.
  final ReputationBand? reputationBand;
  final int? games;

  /// Already formatted by `formatPlayedTime`; null when the server sent no
  /// total at all.
  final String? timePlayed;

  /// Already formatted by `completedPct`, which yields [unknownStat] for an
  /// account that has never finished a game.
  final String completed;

  final int? earned;
  final int? followers;
}
