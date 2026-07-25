/// An external rating site a player can link during onboarding.
enum LinkPlatform {
  lichess(wire: 'LICHESS', label: 'Lichess'),
  chesscom(wire: 'CHESSDOTCOM', label: 'Chess.com');

  const LinkPlatform({required this.wire, required this.label});

  /// The backend enum name.
  final String wire;

  /// Human-readable name shown in the UI.
  final String label;
}

/// Map a backend platform name to the enum; defaults to lichess for unknowns.
LinkPlatform linkPlatformFromWire(String? wire) =>
    LinkPlatform.values.firstWhere(
      (platform) => platform.wire == wire,
      orElse: () => LinkPlatform.lichess,
    );
