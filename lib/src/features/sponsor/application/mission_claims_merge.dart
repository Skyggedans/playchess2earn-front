import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// Folds one push into the claims the player's card already holds.
///
/// Progress and collectable frames put the recipient's own claim in place by
/// its id. A paid frame does the same but pins the state to paid, and the row
/// stays — a player who just collected wants to see that it worked. A fund
/// frame touches every row of its mission; one that says the campaign ended
/// also drops that mission's unpaid rows, whose claims have just expired and
/// would answer a Claim with a 409.
List<MissionClaim> mergeMissionPush(
  List<MissionClaim> claims,
  MissionPush push,
) => switch (push.kind) {
  .progress || .claimable => _upsert(claims, push.claim),
  .paid => _upsert(claims, push.claim?.copyWith(state: .paid)),
  .fund => _fund(claims, push),
  .unknown => claims,
};

List<MissionClaim> _upsert(List<MissionClaim> claims, MissionClaim? claim) {
  if (claim == null) return claims;

  final isHeld = claims.any((row) => row.claimId == claim.claimId);

  return isHeld
      ? claims.map((row) => row.claimId == claim.claimId ? claim : row).toList()
      : [...claims, claim];
}

List<MissionClaim> _fund(List<MissionClaim> claims, MissionPush push) {
  final updated = claims.map(
    (row) => row.missionId == push.missionId
        ? row.copyWith(
            fundLeft: push.fundLeft,
            fundTotal: push.fundTotal,
            isExhausted: push.isExhausted,
          )
        : row,
  );

  return updated
      .where(
        (row) =>
            !push.isEnded ||
            row.missionId != push.missionId ||
            row.state == .paid,
      )
      .toList();
}
