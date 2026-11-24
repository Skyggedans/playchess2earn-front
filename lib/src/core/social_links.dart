/// A channel of ours on a social network, as the footers name and link it.
typedef SocialLink = ({String label, Uri url});

/// Where PlayInChess is on social networks — the chips both footers show.
///
/// One list, so a new or moved channel is one edit. The labels are the
/// networks' own names and are not translated. LinkedIn is the company page's
/// public address: the `/home/?viewAsMember=true` an admin copies from the
/// page is the admin's preview of it.
final List<SocialLink> socialLinks = [
  (label: 'Facebook', url: Uri.parse('https://www.facebook.com/playinchess')),
  (label: 'X', url: Uri.parse('https://x.com/playinchess_com')),
  (
    label: 'LinkedIn',
    url: Uri.parse('https://www.linkedin.com/company/playinchess/'),
  ),
];
