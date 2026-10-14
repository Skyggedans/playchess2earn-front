// Public cross-feature hook for a decided appeal. Consumer: the notifications
// feature, when a TRIBUNAL_APPEAL_DECIDED notification arrives over STOMP, so
// the appeal screen shows the decision and a lifted lock is lifted here too
// without a reload.
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Re-read the signed-in player's appeal and session: the fresh panel decided.
void refreshDecidedAppeal(Ref ref) =>
    ref.read(tribunalActionsProvider.notifier).onAppealDecided();
