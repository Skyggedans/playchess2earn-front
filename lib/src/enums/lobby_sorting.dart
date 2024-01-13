enum LobbySorting {
  creator('creatorNickname'),
  reputation('reputation'),
  awaiting('createdAt'),
  mode('mode'),
  recordable('recordMode'),
  bet('bet');

  const LobbySorting(this.field);

  final String field;
}
