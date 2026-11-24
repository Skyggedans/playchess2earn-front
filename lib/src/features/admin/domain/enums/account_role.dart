/// A role an account holds, as the server names it (EG-827).
///
/// Only [admin] and [moderator] are changed by hand; the rest are code's —
/// [user] at sign-up, [service] for the platform's own accounts. A word this
/// build has not heard of reads as [unknown] rather than blanking the page.
enum AccountRole {
  admin,
  moderator,
  user,
  service,
  anonymous,
  unknown;

  /// The two roles an admin grants and revokes on the roles page.
  static const List<AccountRole> grantable = [.admin, .moderator];

  bool get isGrantable => grantable.contains(this);
}
