import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/fair_play/application/fair_play_consent_provider.dart';
import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';
import 'package:playchess2earn/src/features/fair_play/presentation/dialogs/fair_play_consent_dialog.dart';

/// Public adapter: the gate in front of every paid entry (EG-825).
///
/// Answers true when the player may go on — they already agreed to the
/// current version, or they just did in the dialog this shows — and false when
/// they declined or left to read the fair-play page.
///
/// A record that cannot be read lets the entry through: the server refuses a
/// paid start without consent on its own, and turning a consenting player away
/// over a failed read would be the worse mistake.
///
/// Consumers: puzzles (the entry dialog's start, and play again on a paid
/// result).
Future<bool> ensurePaidPlayConsent(BuildContext context, WidgetRef ref) async {
  final FairPlayConsent consent;

  try {
    consent = await ref.read(getFairPlayConsentUseCaseProvider).call();
  } catch (_) {
    return true;
  }

  if (consent.hasCurrentProctoring) return true;

  if (!context.mounted) return false;

  return showFairPlayConsentDialog(context, version: consent.currentVersion);
}
