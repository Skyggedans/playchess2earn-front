enum GameSide {
  black,
  white;

  GameSide get opposite =>
      this == GameSide.black ? GameSide.white : GameSide.black;
}
