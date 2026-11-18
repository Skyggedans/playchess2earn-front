import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/create_game/integration/draft.dart';
import 'package:playchess2earn/src/features/onboarding/application/onboarding_providers.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/domain/enums/strength_level.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/steps/step_fair_play.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/steps/step_money.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/steps/step_start.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/steps/step_strength.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/widgets/onb_head.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/widgets/onb_nav.dart';

/// The post-signup onboarding wizard (`/onboarding`). Four steps — Strength,
/// Money, Fair play, First action — mirroring `design/Onboarding.html`. UI state
/// lives here via hooks; the backend calls run through [OnboardingController].
class OnboardingPage extends HookConsumerWidget {
  const OnboardingPage({super.key});

  static const int _stepCount = 4;
  static const int _lastStep = _stepCount - 1;

  /// Max width of the centered stage column (mockup `.onb-stage`).
  static const double _stageWidth = 860;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = useState(0);
    final pickedLevel = useState<StrengthLevel?>(null);
    final linkedAccount = useState<LinkedAccount?>(null);
    final isShownToSpectators = useState(false);
    final isBusy = useState(false);
    final restored = ref.watch(onboardingStateProvider).value;

    // A player who linked an account, left and came back finds it linked
    // still: the server keeps the verified link, so seed the strength step
    // from it rather than asking them to link again. Only an empty slot is
    // seeded — a link made on this visit is newer than the read.
    useEffect(() {
      final verified = restored?.links.where((link) => link.verified).toList();

      if (verified == null || verified.isEmpty) return null;

      if (linkedAccount.value == null) {
        linkedAccount.value = verified.firstWhere(
          (link) => link.seedPreview != null,
          orElse: () => verified.first,
        );
      }

      return null;
    }, [restored]);

    // A verified link only unlocks Continue when it produced an importable
    // rating (seed preview). An empty import still needs a self-assessed level.
    final isStrengthReady =
        pickedLevel.value != null || linkedAccount.value?.seedPreview != null;

    Future<void> finish(void Function() navigate) async {
      if (isBusy.value) return;

      isBusy.value = true;

      // Catch, don't just inspect the AsyncValue: anything thrown outside the
      // controller's own guard (it refreshes the signed-in user after the call)
      // would otherwise escape unhandled and leave the button doing nothing at
      // all — no navigation, no error, no clue.
      AsyncValue<void> result;

      try {
        result = await ref
            .read(onboardingControllerProvider.notifier)
            .complete(
              level: pickedLevel.value,
              isShownToSpectators: isShownToSpectators.value,
            );
      } catch (error, stackTrace) {
        result = AsyncValue.error(error, stackTrace);
      }

      isBusy.value = false;

      if (!context.mounted) return;

      if (result.hasError) {
        final t = context.t.onboarding.finish;

        // Kept up until it is answered (a snackbar with an action persists):
        // Try again sends the same completion and, once it lands, goes where
        // the card that failed was going.
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(t.error),
              action: SnackBarAction(
                label: t.retry,
                onPressed: () => finish(navigate),
              ),
            ),
          );

        return;
      }

      navigate();
    }

    final body = switch (step.value) {
      0 => StepStrength(
        pickedLevel: pickedLevel.value,
        onPick: (value) => pickedLevel.value = value,
        linkedAccount: linkedAccount.value,
        onLinked: (value) => linkedAccount.value = value,
      ),
      1 => const StepMoney(),
      2 => StepFairPlay(
        isShownToSpectators: isShownToSpectators.value,
        onSpectatorsChanged: (value) => isShownToSpectators.value = value,
      ),
      _ => StepStart(
        isBusy: isBusy.value,
        // `finish` completes onboarding before it navigates, which is what makes
        // /puzzles stick: the router bounces a signed-in user with no completion
        // date straight back to /onboarding.
        onPuzzle: () => finish(() => const PuzzlesRoute().go(context)),
        // The card promises no stakes, so the form it lands on is already
        // free: left at the default 10 with an empty wallet, its only action
        // was "Add funds" (EG-720).
        onFreeGame: () => finish(() {
          ref.read(newGameDraftProvider.notifier).playFree();

          const HomeRoute().go(context);
        }),
        // The real deposit lives in the wallet: hand the fresh player over to
        // their Wallet tab (balance, Add funds / Withdraw, history) rather than
        // to a bare `/add-funds` dialog with no page under it.
        onDeposit: () =>
            finish(() => const MyProfileTabRoute('wallet').go(context)),
        onExplore: () => finish(() => const HomeRoute().go(context)),
      ),
    };

    return Scaffold(
      key: E2eKeys.onboardingPage,
      backgroundColor: Palette.navy1,
      body: SafeArea(
        child: Column(
          children: [
            OnbHead(
              step: step.value,
              total: _stepCount,
              showSkip: step.value != _lastStep,
              onSkip: () => step.value = _lastStep,
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: _stageWidth,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(28, 6, 28, 6),
                          child: body,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _stageWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(28, 12, 28, 20),
                  child: OnbNav(
                    onBack: step.value > 0
                        ? () => step.value = step.value - 1
                        : null,
                    onNext: step.value < _lastStep
                        ? () => step.value = step.value + 1
                        : null,
                    isNextEnabled: step.value != 0 || isStrengthReady,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
