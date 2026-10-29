import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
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
/// Known limit: only a mounted notice hears an announcement. One made while
/// the shell is not on screen — a full-bleed page or a gate in front of it —
/// is not said, and stays announced until the next one of the other kind.
class CaptureWithdrawnNotice extends ConsumerWidget {
  const CaptureWithdrawnNotice({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(captureWithdrawnProvider, (_, withdrawal) {
      if (withdrawal == null) return;

      final t = context.t.recording.capture;

      AppSnack.of(context).error(switch (withdrawal) {
        .lobbyGame => t.withdrawnGame,
        .search => t.withdrawnSearch,
      });

      if (withdrawal == .lobbyGame) ref.invalidate(walletBalanceProvider);

      ref.read(captureWithdrawnProvider.notifier).clear();
    });

    return const SizedBox.shrink();
  }
}
