import 'package:chessground/chessground.dart' as cg;

/// A curated subset of chessground's piece sets, offered in Settings. The
/// [wireKey] (identical to the chessground key) is what's persisted; the
/// backend stores it as a free-form string.
enum ChessPieceSet {
  cburnett('CBurnett'),
  merida('Merida'),
  alpha('Alpha'),
  staunty('Staunty'),
  horsey('Horsey'),
  gioco('Gioco'),
  maestro('Maestro'),
  pixel('Pixel');

  const ChessPieceSet(this.label);

  /// The default set (also chessground's own default).
  static const ChessPieceSet defaultSet = cburnett;

  /// Human-readable name shown under the tile.
  final String label;

  /// The persisted key (matches the chessground piece-set key).
  String get wireKey => name;

  /// The chessground piece set this maps to.
  cg.PieceSet get pieceSet => switch (this) {
    .cburnett => cg.PieceSet.cburnett,
    .merida => cg.PieceSet.merida,
    .alpha => cg.PieceSet.alpha,
    .staunty => cg.PieceSet.staunty,
    .horsey => cg.PieceSet.horsey,
    .gioco => cg.PieceSet.gioco,
    .maestro => cg.PieceSet.maestro,
    .pixel => cg.PieceSet.pixel,
  };

  /// The piece image assets, for tile previews and the board.
  cg.PieceAssets get assets => pieceSet.assets;

  /// Resolve a persisted [key] back to a set, falling back to the default on an
  /// unknown key (so a catalog change can't crash deserialization).
  static ChessPieceSet fromWireKey(String key) =>
      values.firstWhere((s) => s.wireKey == key, orElse: () => defaultSet);
}

/// A curated subset of chessground's board colour schemes, offered in Settings.
enum ChessBoardTheme {
  brown('Brown'),
  blue('Blue'),
  green('Green'),
  wood('Wood'),
  marble('Marble'),
  maple('Maple'),
  purple('Purple'),
  ic('IC');

  const ChessBoardTheme(this.label);

  /// The default theme (also chessground's own default).
  static const ChessBoardTheme defaultTheme = brown;

  final String label;

  /// The persisted key (matches the chessground colour-scheme key).
  String get wireKey => name;

  /// The chessground colour scheme this maps to.
  cg.ChessboardColorScheme get colorScheme => switch (this) {
    .brown => cg.ChessboardColorScheme.brown,
    .blue => cg.ChessboardColorScheme.blue,
    .green => cg.ChessboardColorScheme.green,
    .wood => cg.ChessboardColorScheme.wood,
    .marble => cg.ChessboardColorScheme.marble,
    .maple => cg.ChessboardColorScheme.maple,
    .purple => cg.ChessboardColorScheme.purple,
    .ic => cg.ChessboardColorScheme.ic,
  };

  static ChessBoardTheme fromWireKey(String key) =>
      values.firstWhere((t) => t.wireKey == key, orElse: () => defaultTheme);
}

/// Who is allowed to reach the user through a given surface (challenges,
/// messages, online status).
enum AudiencePolicy { everyone, friends, nobody }
