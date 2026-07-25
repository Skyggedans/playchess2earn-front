import 'package:flutter/material.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// One identity row in the profile "About me" card: either a chess-federation
/// membership id or a social handle. [value] is the raw id/handle as stored on
/// the user (already trimmed, guaranteed non-empty).
typedef IdentityLink = ({IdentityLinkKind kind, String value});

/// The kinds of identity link the About card can show, in display order:
/// chess federations first (this is a chess app), then the online chess sites,
/// then social handles.
enum IdentityLinkKind {
  fide,
  uscf,
  ecf,
  lichess,
  chessdotcom,
  twitch,
  youtube,
  x,
  discord,
}

extension IdentityLinkKindX on IdentityLinkKind {
  /// The leading label. Federations prefix their id — a bare membership number
  /// is meaningless on its own — while socials show only the handle, so their
  /// label is empty.
  String get label => switch (this) {
    .fide => 'FIDE',
    .uscf => 'USCF',
    .ecf => 'ECF',
    .lichess => 'Lichess',
    .chessdotcom => 'Chess.com',
    .twitch || .youtube || .x || .discord => '',
  };

  IconData get icon => switch (this) {
    .fide => Icons.public,
    .uscf => Icons.flag_outlined,
    .ecf => Icons.flag_outlined,
    .lichess => Icons.grid_view_outlined,
    .chessdotcom => Icons.grid_view_outlined,
    .twitch => Icons.videogame_asset_outlined,
    .youtube => Icons.play_circle_outline,
    .x => Icons.alternate_email,
    .discord => Icons.forum_outlined,
  };
}

/// The non-empty identity rows for [user], in [IdentityLinkKind] order.
/// Blank/whitespace-only fields are dropped so the card renders only real links.
List<IdentityLink> identityLinksOf(User user) {
  final candidates = <IdentityLink>[
    (kind: .fide, value: user.fide ?? ''),
    (kind: .uscf, value: user.uscf ?? ''),
    (kind: .ecf, value: user.ecf ?? ''),
    (kind: .lichess, value: user.lichess ?? ''),
    (kind: .chessdotcom, value: user.chessdotcom ?? ''),
    (kind: .twitch, value: user.twitch ?? ''),
    (kind: .youtube, value: user.youtube ?? ''),
    (kind: .x, value: user.x ?? ''),
    (kind: .discord, value: user.discord ?? ''),
  ];

  return candidates
      .map((link) => (kind: link.kind, value: link.value.trim()))
      .where((link) => link.value.isNotEmpty)
      .toList();
}
