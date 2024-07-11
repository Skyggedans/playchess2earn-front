enum LobbySorting {
  creator('creatorNickname'),
  reputation('reputation'),
  awaiting('createdAt'),
  type('type'),
  recordable('recordable'),
  bet('bet');

  const LobbySorting(this.field);

  final String field;
}
