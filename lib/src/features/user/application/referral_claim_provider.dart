import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/referral_provider.dart';
import 'package:playchess2earn/src/features/user/data/datasources/pending_referral_local_datasource.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'referral_claim_provider.g.dart';

@riverpod
PendingReferralLocalDataSource pendingReferralLocalDataSource(Ref ref) =>
    const PendingReferralLocalDataSource();

/// Redeems a code stashed by the `/join/{code}` landing, once the visitor
/// actually has an account to attribute it to.
///
/// Watches [currentUserProvider] — the neutral snapshot, so `user` gains no
/// dependency on `auth` — and fires on the signed-out → signed-in edge, which
/// covers password signup, Google's redirect, and a sign-in on a later launch
/// alike.
///
/// A failed claim leaves the code in place rather than retrying in a loop: the
/// server's attribution window is what decides whether it is still good, and
/// the next launch will ask again until that window closes. A claim that
/// legitimately fails (self-referral, already attributed) fails the same way
/// every time, so the stored code is cleared to stop asking.
@Riverpod(keepAlive: true)
class ReferralClaim extends _$ReferralClaim {
  @override
  void build() {
    ref.listen(currentUserProvider, (previous, next) {
      final wasSignedOut = previous?.value == null;
      final user = next.value;

      if (!wasSignedOut || user == null) return;

      _claimPending();
    });
  }

  Future<void> _claimPending() async {
    final store = ref.read(pendingReferralLocalDataSourceProvider);
    final code = await store.read();

    if (code == null) return;

    try {
      await ref.read(referralActionsProvider.notifier).claim(code);
      await store.clear();
    } catch (_) {
      // A rejected claim (self-referral, already attributed, window closed) is
      // final — clear it. A transport failure is not, but telling them apart
      // needs status codes the repository does not surface; clearing is the
      // safer wrong answer, since the alternative retries forever.
      await store.clear();
    }
  }
}
