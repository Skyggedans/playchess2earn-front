/// Whether a brand's line of business needs a human before we carry it.
///
/// This is the one compliance gate the platform actually runs, and the client
/// says so rather than implying the other four from the design exist. It knows
/// nothing about the viewer's jurisdiction and nothing about their age.
enum SponsorCategoryPolicy {
  allowed,
  restricted,
  blocked,

  /// A policy this build predates. Treated as [restricted] — the cautious read.
  unknown;

  bool get needsReview => this != allowed;
}

/// Where a brand is in its life on the platform.
enum SponsorStatus {
  draft,
  pendingReview,
  verified,
  restricted,
  rejected,
  closed,

  /// A state this build predates. Rendered neutrally rather than crashing.
  unknown;

  /// Whether the brand may fund anything right now.
  bool get canSpend => this == verified;

  /// Whether `/sponsor/{slug}` renders it to the world.
  ///
  /// A suspended brand keeps its page: the events it already funded are real
  /// and it is named on them, so taking the page down would orphan every link
  /// on those tournaments.
  bool get isPublicFacing => this == verified || this == restricted;
}

/// What a person may do on behalf of a brand.
enum SponsorRole {
  owner,
  manager,
  finance,
  analyst,
  unknown;

  bool get canEditBrand => this == owner || this == manager;

  bool get canSpend => this == owner || this == finance;

  bool get canManageMembers => this == owner;
}
