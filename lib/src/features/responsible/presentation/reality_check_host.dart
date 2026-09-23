import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/auth/integration/auth_adapter.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/features/responsible/application/reality_check_provider.dart';
import 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart';
import 'package:playchess2earn/src/features/responsible/presentation/dialogs/rg_reality_dialog.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';

/// Puts the reality check somewhere it can actually appear.
///
/// Sits in `MaterialApp.builder`, above the router and below
/// `TranslationProvider`, because the reminder is not a destination: a route
/// would be back-navigable and would land in history, and this is an
/// interruption.
///
/// That position is also above the Navigator, so the dialog cannot be opened
/// from this widget's own context. The app hands in its [navigatorKey] rather
/// than the feature reaching into the router for it — the dependency points the
/// way the rest of them do.
///
/// **Never while you're on the clock.** A reminder that comes due mid-game is
/// deferred, not dropped — it fires the moment the last game ends, which is the
/// "between games" the copy promises.
class RealityCheckHost extends HookConsumerWidget {
  const RealityCheckHost({
    super.key,
    required this.navigatorKey,
    required this.child,
  });

  /// Twenty seconds is plenty: the shortest interval on offer is thirty
  /// minutes, and this runs for the whole session.
  static const _tick = Duration(seconds: 20);

  /// The root navigator the reminder is shown on.
  final GlobalKey<NavigatorState> navigatorKey;

  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = useState(DateTime.now());
    final isShowing = useRef(false);

    useInterval(() => now.value = DateTime.now(), _tick);

    final isPlaying =
        ref.watch(runningGamesProvider).value?.isNotEmpty ?? false;
    final session = ref.read(realityCheckSessionProvider.notifier);

    // A hook's effect runs inside build, and a provider may not change while
    // the tree is building (riverpod asserts it in a debug build — the web
    // E2E ran into it on the first game page it opened), so the sitting
    // starts just after the build that saw the game.
    useEffect(() {
      if (isPlaying) Future<void>(session.observePlay);

      return null;
    }, [isPlaying]);

    // Read, not watched, for the same reason: the decision is taken on the
    // tick, and re-running it on every unrelated rebuild would race the dialog.
    final isDue = ref.watch(isRealityCheckDueProvider);

    useEffect(() {
      if (!isDue || isPlaying || isShowing.value) return null;

      final dialogContext = navigatorKey.currentContext;

      if (dialogContext == null) return null;

      isShowing.value = true;

      _show(dialogContext, ref).whenComplete(() => isShowing.value = false);

      return null;
    }, [isDue, isPlaying, now.value]);

    return child ?? const SizedBox.shrink();
  }

  Future<void> _show(BuildContext context, WidgetRef ref) async {
    final pulse = await ref.read(realityCheckPulseProvider.future);
    final startedAt = ref.read(realityCheckSessionProvider).startedAt;
    final minutes =
        ref.read(responsibleProvider).value?.realityCheckMinutes ?? 60;

    if (!context.mounted || startedAt == null) return;

    ref.read(realityCheckSessionProvider.notifier).markShown();

    final choice = await showDialog<RgRealityChoice>(
      context: context,
      useRootNavigator: true,
      builder: (_) => RgRealityDialog(
        elapsed: DateTime.now().difference(startedAt),
        moneyGames: pulse?.moneyGames ?? 0,
        netResultUsd: pulse?.netResultUsd ?? 0,
        intervalMinutes: minutes,
      ),
    );

    if (choice == RgRealityChoice.logOut) {
      await signOutCurrentUserFromWidget(ref);

      return;
    }

    if (choice != RgRealityChoice.takeBreak) return;

    ref.read(moneyPlayPauseProvider.notifier).startBreather();

    // The mockup's own sentence, and the only thing it draws for a break. It
    // was written, translated and never shown, next to a pause nothing read.
    final navigatorContext = navigatorKey.currentContext;

    if (navigatorContext != null && navigatorContext.mounted) {
      AppSnack.of(
        navigatorContext,
      ).confirm(navigatorContext.t.responsible.reality.breakToast);
    }

    await ref.read(realityCheckSessionProvider.notifier).reset();
  }
}
