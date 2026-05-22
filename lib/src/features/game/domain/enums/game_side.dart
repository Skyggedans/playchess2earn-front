enum GameSide {
  black,
  white;

  GameSide get opposite => this == .black ? .white : .black;
}
