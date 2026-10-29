// Public cross-feature hooks for the two Tribunal notifications that change
// what the Tribunal tab shows. Consumer: the notifications feature, when a
// TRIBUNAL_VERDICT or TRIBUNAL_CASE_OPENED arrives over STOMP, so the list,
// the tab badge and the archive stop being yesterday's the moment the player
// is told otherwise.
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Re-read the open cases, the tab counter and the verdict archive: a case has
/// been decided, which moves it out of the first and into the last.
void refreshAfterVerdict(Ref ref) =>
    ref.read(tribunalActionsProvider.notifier).onVerdictArrived();

/// Re-read the open cases and the tab counter: a fresh case wants reviewers.
void refreshAfterCaseOpened(Ref ref) =>
    ref.read(tribunalActionsProvider.notifier).onCaseOpened();
