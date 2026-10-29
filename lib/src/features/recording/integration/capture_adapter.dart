import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// The server's code for a second recorded seat while one is already held.
const _fullTableHeldCode = 'FULL_TABLE_HELD';

/// Public adapter: what to tell a player whose Full seat was refused before
/// any server call — the browser did not hand over every source the table
/// captures, or a recorded table already holds their capture.
///
/// One sentence per refusal, picked in this order: a table already held; a
/// tab or a window picked where the whole screen was asked for; otherwise the
/// missing sources, named camera, screen and microphone in the order the form
/// draws them, with how to allow them in the browser — and the whole-screen
/// sentence after it when a tab or a window was picked as well.
String captureRefusalText(BuildContext context, CaptureRefusal refusal) {
  final t = context.t.recording.capture;

  if (refusal.isTableHeld) return t.fullTableHeld;

  final missing = CaptureSource.values.where(refusal.missing.contains).toList();

  if (missing case [.screen] when refusal.isWrongSurface) {
    return t.wholeScreenOnly;
  }

  final names = missing
      .map(
        (source) => switch (source) {
          .camera => t.sourceCamera,
          .screen => t.sourceScreen,
          .microphone => t.sourceMicrophone,
        },
      )
      .toList();

  final sentences = [
    t.requires(sources: _listed(names, and: t.and)),
    t.howToAllow,
    if (refusal.isWrongSurface) t.wholeScreenOnly,
  ];

  return sentences.join(' ');
}

/// Public adapter: what to say when the server refused a seat because the
/// player already holds a recorded table — the same sentence as the client's
/// own refusal — or null when the failure was something else and the caller's
/// own message is the right one.
String? fullTableHeldText(BuildContext context, Object error) =>
    apiErrorCodeOf(error) == _fullTableHeldCode
    ? context.t.recording.capture.fullTableHeld
    : null;

/// Public adapter: lets go of the capture held for the game [gameId], waiting
/// or seated — for a table its owner cancelled. A grant held for another game,
/// or for a search, is left alone.
Future<void> releaseCaptureFor(Ref ref, String gameId) =>
    ref.read(captureGrantProvider.notifier).releaseFor(gameId);

/// "a", "a and b", "a, b and c".
String _listed(List<String> names, {required String and}) => switch (names) {
  [] => '',
  [final only] => only,
  [...final rest, final last] => '${rest.join(', ')} $and $last',
};
