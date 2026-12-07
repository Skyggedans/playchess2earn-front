/// How strong the computer plays (EG-883) — three steps, each named by the
/// rating it plays at, roughly.
enum BotLevel {
  easy(1000),
  medium(1500),
  hard(2000);

  const BotLevel(this.rating);

  /// The rating the level plays at, about.
  final int rating;
}
