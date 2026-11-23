/// Where every "Contact support" in the app writes to — the address the system
/// screens print. One constant, so a change of mailbox is one edit.
const String supportEmail = 'info@playinchess.com';

/// A mail to support, with what the person is writing about already filled in.
///
/// The fallback of every chat entry where there is no chat, and the only door
/// on the screens where the chat is the wrong one (a ban, an appeal, Careers).
Uri supportMailto({String? subject, String? body}) {
  final query = {'subject': ?subject, 'body': ?body};

  return Uri(
    scheme: 'mailto',
    path: supportEmail,
    queryParameters: query.isEmpty ? null : query,
  );
}

/// Where a brand writes about sponsorship: the same mailbox, with the subject
/// telling the reader what the mail is about. One address until there is a
/// reason for two.
final Uri sponsorshipMailto = supportMailto(subject: 'Sponsorship');
