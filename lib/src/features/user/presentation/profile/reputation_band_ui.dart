import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';

/// Presentation metadata for [ReputationBand] — the colour it renders in, and
/// its localized name and consequences.
///
/// Kept out of the domain enum, which mirrors the backend and stays
/// presentation-free (cf. [ReputationSource], which is likewise bare and gets
/// switched on in the widgets).
extension ReputationBandUi on ReputationBand {
  Color get color => switch (this) {
    .excellent => Palette.green,
    .good => Palette.yellow,
    .warning => const Color(0xFFF0A13B),
    .restricted => Palette.red,
    .suspended => Palette.red,
  };

  String label(BuildContext context) {
    final rep = context.t.user.profile.reputation;

    return switch (this) {
      .excellent => rep.bandExcellent,
      .good => rep.bandGood,
      .warning => rep.bandWarning,
      .restricted => rep.bandRestricted,
      .suspended => rep.bandSuspended,
    };
  }

  String perks(BuildContext context) {
    final rep = context.t.user.profile.reputation;

    return switch (this) {
      .excellent => rep.perksExcellent,
      .good => rep.perksGood,
      .warning => rep.perksWarning,
      .restricted => rep.perksRestricted,
      .suspended => rep.perksSuspended,
    };
  }
}
