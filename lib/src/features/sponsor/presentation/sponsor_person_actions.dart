import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// What "Message" on the "Behind the sponsor" card does for this viewer.
enum PersonMessageAction {
  /// Not offered: the person takes messages only from friends, or is the
  /// viewer, or the server sent nothing to open a conversation with.
  hidden,

  /// Shown to a guest, and leads to sign-in — the conversation call itself
  /// would only be refused.
  signIn,

  /// Opens a conversation with the person.
  open,
}

/// What the card may offer the viewer.
typedef SponsorPersonActions = ({
  PersonMessageAction message,
  bool canCreateTournament,
});

/// Decides both actions from what the page and the session already know.
///
/// "Message" follows the person's own policy rather than always showing: the
/// default is friends-only, so an unconditional button would mostly end in a
/// refusal. "Create tournament" attaches the brand to an event, which spends
/// its money — only an owner or a finance member of *this* brand may, and the
/// server refuses everybody else.
SponsorPersonActions sponsorPersonActions({
  required SponsorPerson person,
  required String slug,
  required int? viewerId,
  required List<BrandSummary> myBrands,
}) {
  final personId = person.userId;
  final PersonMessageAction message = switch (viewerId) {
    _ when personId == null || !person.acceptsMessages => .hidden,
    null => .signIn,
    _ when viewerId == personId => .hidden,
    _ => .open,
  };

  final canCreateTournament =
      viewerId != null &&
      myBrands.any((brand) => brand.slug == slug && brand.myRole.canSpend);

  return (message: message, canCreateTournament: canCreateTournament);
}
