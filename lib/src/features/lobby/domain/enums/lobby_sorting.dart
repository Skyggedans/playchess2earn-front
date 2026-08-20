/// Which way `GET /lobby` should order the waiting list.
///
/// [field] is a real property path on the backend's `LobbyGame`: Spring Data
/// resolves it against the entity, so a name the entity does not carry comes
/// back 400, not ignored. Reputation is the case that bites — it lives on the
/// creator, not on the game, so it has to be reached through the association.
///
/// None of these is the primary key. `LobbyRepository.filter` hard-codes
/// `ORDER BY l.commission desc` and Spring appends this ordering after it, so a
/// boosted game outranks whatever the viewer picked. That is the paid-priority
/// promise, not a bug — but it means the UI must not claim otherwise.
enum LobbySorting {
  creator('creatorNickname'),
  reputation('creator.reputation', .desc),
  awaiting('createdAt'),
  newest('createdAt', .desc),
  type('type'),
  recordable('recordable'),
  bet('bet', .desc);

  const LobbySorting(this.field, [this.direction = .asc]);

  final String field;
  final LobbySortDirection direction;

  /// The `sort=` value the endpoint expects: `field,direction`. Without the
  /// direction Spring defaults to ascending, which reads backwards for stake
  /// and reputation.
  String get query => '$field,${direction.name}';
}

/// Spelled the way Spring parses it — `Sort.Direction.fromString` accepts only
/// `asc` and `desc`.
enum LobbySortDirection { asc, desc }
