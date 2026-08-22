import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';

/// What a brand's status is called, and what it means for its owner.
///
/// Localised here rather than on the enum: the enum is domain, and a domain
/// type that reaches for a `BuildContext` has stopped being one.
String statusLabel(BuildContext context, SponsorStatus status) {
  final t = context.t.sponsor.brand.status;

  return switch (status) {
    .draft => t.draft,
    .pendingReview => t.pendingReview,
    .verified => t.verified,
    .restricted => t.restricted,
    .rejected => t.rejected,
    .closed => t.closed,
    .unknown => t.unknown,
  };
}

/// The sentence under the status chip. Null for a status with nothing to add.
String? statusHint(BuildContext context, SponsorStatus status) {
  final t = context.t.sponsor.brand.statusHint;

  return switch (status) {
    .draft => t.draft,
    .pendingReview => t.pendingReview,
    .verified => t.verified,
    .restricted => t.restricted,
    .rejected => t.rejected,
    .closed => t.closed,
    .unknown => null,
  };
}

Color statusTone(SponsorStatus status) => switch (status) {
  .verified => Palette.green,
  .pendingReview => Palette.yellow,
  .restricted || .rejected => Palette.red,
  .draft || .closed || .unknown => Palette.inkFaint,
};

String roleLabel(BuildContext context, SponsorRole role) {
  final t = context.t.sponsor.brand.members;

  return switch (role) {
    .owner => t.roleOwner,
    .manager => t.roleManager,
    .finance => t.roleFinance,
    .analyst => t.roleAnalyst,
    .unknown => t.roleUnknown,
  };
}
