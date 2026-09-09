import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_refusal.dart';

/// What to say when a money action was refused by the player's own
/// responsible-play settings — or null when the failure was something else and
/// the caller's own message is the right one.
///
/// Deliberately a string rather than an exception type: not one caller branches
/// on *which* refusal it was, they all only need the sentence, and a type that
/// exists solely to be caught and stringified is ceremony. The five codes were
/// reaching the client already — nothing in `lib/` read them, so a timed-out
/// player was told "something went wrong" in the lobby, on an invite and in a
/// tournament alike.
String? responsibleRefusalText(BuildContext context, Object error) {
  final refusal = ResponsibleRefusal.fromCode(apiErrorCodeOf(error));

  if (refusal == null) return null;

  final t = context.t.responsible.refused;

  return switch (refusal) {
    .depositLimit => t.depositLimit,
    .stakeLimit => t.stakeLimit,
    .lossLimit => t.lossLimit,
    .timeoutActive => t.timeoutActive,
    .selfExcluded => t.selfExcluded,
  };
}
