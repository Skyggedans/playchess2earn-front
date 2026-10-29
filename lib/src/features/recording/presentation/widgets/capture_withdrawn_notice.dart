import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

/// Tells a player why their Full table went away without them: the screen
/// share stopped while it waited, so the capture withdrew the lobby game —
/// refunding the stake — or left the search.
///
/// Mounted once, in the shell, because the share can stop on any page: the
/// browser's own "Stop sharing" bar is not part of the app, and the creator
/// may be anywhere in it while their table waits. It draws nothing; the
/// sentence is the app's toast.
///
/// Reacts in a listener rather than in [build], so a rebuild never says it
/// twice, and clears the announcement once said. A withdrawn lobby game also
/// refreshes the balance, since the cancel put the stake back and the header
/// pill would otherwise keep the old figure.
///
/// An announcement made while no notice was mounted — the shell behind a
/// full-bleed page or a gate — is said when one mounts. Left standing, it
/// would make the next withdrawal of its kind the same value again, which
/// notifies nobody: no sentence, no refreshed balance, and no way home for the
/// search page.
class CaptureWithdrawnNotice extends HookConsumerWidget {
  const CaptureWithdrawnNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void say(CaptureWithdrawal? withdrawal) {
      if (withdrawal == null) return;

      final t = context.t.recording.capture;

      AppSnack.of(context).error(switch (withdrawal) {
        .lobbyGame => t.withdrawnGame,
        .search => t.withdrawnSearch,
      });

      if (withdrawal == .lobbyGame) ref.invalidate(walletBalanceProvider);

      ref.read(captureWithdrawnProvider.notifier).clear();
    }

    ref.listen(captureWithdrawnProvider, (_, withdrawal) => say(withdrawal));

    // After the first frame rather than in it: neither the messenger nor a
    // provider may change while the tree is building.
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) say(ref.read(captureWithdrawnProvider));
      });

      return null;
    }, const []);

    return const SizedBox.shrink();
  }
}
