/// Self-assessment buckets from the onboarding Strength step. [startRating] is
/// shown to the user ("Start at ~1200"); the real seed is resolved server-side.
enum StrengthLevel {
  newcomer(wire: 'NEWCOMER', startRating: 800),
  casual(wire: 'CASUAL', startRating: 1200),
  club(wire: 'CLUB', startRating: 1600),
  titled(wire: 'TITLED', startRating: 2100);

  const StrengthLevel({required this.wire, required this.startRating});

  /// The backend enum name sent in the complete request.
  final String wire;

  /// The advertised starting rating for this bucket.
  final int startRating;
}
