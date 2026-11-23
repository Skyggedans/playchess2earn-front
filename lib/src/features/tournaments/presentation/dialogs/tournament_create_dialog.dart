import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/responsible/integration/refusal_adapter.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/integration/providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/enums/tournament_create_refusal.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_refusals.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/wizard/wizard_steps.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

/// What a caller draws across the top of the wizard: given the step the wizard
/// is on, a way to move it to an earlier step, and a way to close it.
///
/// The brand launch flow hands in its seven-step rail this way. The page's own
/// rail is behind the dialog's barrier, where a click would only dismiss the
/// wizard, so the wizard carries the rail itself.
typedef WizardHeaderBuilder =
    Widget Function(
      BuildContext context,
      TournamentWizardStep step,
      ValueChanged<TournamentWizardStep> goTo,
      VoidCallback close,
    );

/// Opens the five-step create wizard.
///
/// Returns the created tournament's id, or null if the organizer backed out.
/// The brand launch flow needs to know — it draws a confirmation step of its
/// own afterwards, and it must not draw it for a tournament that was never
/// created.
///
/// [closesOnCreate] hands that flow the wizard's last step as well: the dialog
/// pops the moment the tournament exists instead of drawing its own
/// confirmation, so the caller decides where the organizer lands. Two
/// confirmations for one event would be one too many, and the storyboard's
/// seventh step belongs to the page that drew the first six.
///
/// [onStepChanged] tells the caller which step the wizard is on — on open, and
/// on every change after it — so a rail drawn behind the modal can keep up
/// with the one inside it.
///
/// [headerBuilder] draws something across the top of the wizard; see
/// [WizardHeaderBuilder].
Future<String?> showTournamentCreateDialog(
  BuildContext context, {
  bool closesOnCreate = false,
  ValueChanged<TournamentWizardStep>? onStepChanged,
  WizardHeaderBuilder? headerBuilder,
}) {
  // The wizard mounts in the root view, outside the shell's inherited widgets
  // (Flutter 3.44), so the router comes from the context that opens it.
  final router = GoRouter.maybeOf(context);

  return showDialog<String>(
    context: context,
    barrierColor: Palette.overlayScrim,
    builder: (_) => TournamentCreateDialog(
      closesOnCreate: closesOnCreate,
      onStepChanged: onStepChanged,
      headerBuilder: headerBuilder,
      router: router,
    ),
  );
}

/// Format → prizes → sponsorship → rules → review, then the created event.
///
/// The steps are ordered by what the organizer must decide before they can
/// decide the next thing: the field cannot be priced before the format is
/// chosen, and nothing can be reviewed until it is.
class TournamentCreateDialog extends HookConsumerWidget {
  const TournamentCreateDialog({
    super.key,
    this.closesOnCreate = false,
    this.router,
    this._onStepChanged,
    this._headerBuilder,
  });

  /// Pop with the new tournament's id instead of drawing the created step.
  final bool closesOnCreate;

  /// The app's router, taken from the context that opened the wizard: a
  /// dialog's own context reaches no [GoRouter] (Flutter 3.44). Null when the
  /// host has none at all, as in a widget test that pages by hand.
  final GoRouter? router;

  /// Told which step the wizard is on: the first as soon as it opens, then
  /// every change, the created step included.
  final ValueChanged<TournamentWizardStep>? _onStepChanged;

  /// Drawn above the step, when the caller has something to show there.
  final WizardHeaderBuilder? _headerBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final step = useState(TournamentWizardStep.format);
    final isBusy = useState(false);
    final created = useState<Tournament?>(null);

    // Why the last attempt was refused, in the organizer's words, for the
    // footer of the review step — where what was refused can still be changed.
    // Cleared when the step changes and when the next attempt starts: a
    // sentence about the last attempt must not follow them around the wizard.
    final error = useState<String?>(null);

    // The refusal behind the sentence, for the one the footer can act on:
    // an organizer whose wallet is short is offered the deposit right here.
    final refusal = useState<TournamentCreateRefusal?>(null);
    final draft = ref.watch(tournamentCreateControllerProvider);
    final controller = ref.read(tournamentCreateControllerProvider.notifier);

    // After the frame, not from inside it: an effect runs during build, and
    // the listener answers by setting state on a page behind the modal — a
    // sibling route, which a build in progress is not allowed to dirty.
    useEffect(() {
      final listener = _onStepChanged;

      if (listener == null) return null;

      final current = step.value;

      WidgetsBinding.instance.addPostFrameCallback((_) => listener(current));

      return null;
    }, [step.value]);

    // `maybePop` from inside a dialog does nothing on this Flutter (3.44): the
    // route it would ask is not the one on screen. Pop the app's own.
    void close() {
      if (!isBusy.value) Navigator.of(context, rootNavigator: true).pop();
    }

    // This Flutter (3.44) mounts a dialog outside the app's shortcut tree, so
    // Escape never reaches the route and no dialog closes on it. Bind it here,
    // while the wizard is up, with the same lock as every other way out.
    useEffect(() {
      bool onKey(KeyEvent event) {
        if (event is! KeyDownEvent ||
            event.logicalKey != LogicalKeyboardKey.escape) {
          return false;
        }

        close();

        return true;
      }

      HardwareKeyboard.instance.addHandler(onKey);

      return () => HardwareKeyboard.instance.removeHandler(onKey);
    }, const []);

    void goTo(TournamentWizardStep next) {
      error.value = null;
      refusal.value = null;
      step.value = next;
    }

    /// The deposit dialog over the wizard, on the same navigator: the draft
    /// stays where it is, and the organizer comes back to a Create button.
    Future<void> topUp() => showDialog<void>(
      context: context,
      barrierColor: Palette.overlayScrim,
      builder: (_) => WalletDepositDialog(prefillUsd: draft.deposit),
    );

    /// What the server documents as the client's move after these two: the
    /// campaign named in the draft is not the one that will take the event,
    /// so it comes off the draft and the brand's list is read again — the
    /// next attempt is funded from the brand's own budget, or the organizer
    /// picks a live campaign afresh on the launch page.
    void dropCampaign() {
      controller.setSponsorCampaign(null);

      final slug = ref
          .read(myBrandsProvider)
          .value
          ?.where((brand) => brand.id == draft.sponsorId)
          .firstOrNull
          ?.slug;

      if (slug != null) ref.invalidate(brandCampaignsProvider(slug));
    }

    Future<void> submit() async {
      if (isBusy.value) return;

      isBusy.value = true;
      error.value = null;
      refusal.value = null;

      try {
        final tournament = await ref
            .read(createTournamentUseCaseProvider)
            .call(draft);

        if (!context.mounted) return;

        created.value = tournament;

        if (closesOnCreate) {
          Navigator.of(context).pop(tournament.id);

          return;
        }

        step.value = .done;
      } on Object catch (cause) {
        if (!context.mounted) return;

        final t = context.t.tournaments;

        // The player's own limits first — they are one feature's sentence on
        // every money action. Then the reasons a create is refused for; then
        // the server's own wording, which beats "something went wrong" for
        // the validations that stay uncoded.
        error.value =
            responsibleRefusalText(context, cause) ??
            tournamentCreateRefusalText(
              context,
              cause,
              brandName: draft.sponsorName,
            ) ??
            switch (apiErrorMessageOf(cause)) {
              final message? => t.errors.createWithReason(reason: message),
              null => t.errors.create,
            };

        final refused = TournamentCreateRefusal.fromCode(apiErrorCodeOf(cause));

        refusal.value = refused;

        if (refused == .sponsorCampaignNotLive || refused == .campaignChanged) {
          dropCampaign();
        }
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    final header = _headerBuilder;

    Widget body() => Column(
      crossAxisAlignment: .stretch,
      children: [
        if (header != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 18, 26, 0),
            child: header(
              context,
              step.value,
              // Never while posting: the draft is being sent as it stands.
              (next) {
                if (!isBusy.value) goTo(next);
              },
              () => close(),
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(26),
            child: step.value == .done
                ? WizardCreatedStep(
                    tournament: created.value!,
                    onOpen: () {
                      Navigator.of(context).pop(created.value!.id);
                      router?.go(TournamentRoute(created.value!.id).location);
                    },
                  )
                : _StepBody(step: step.value),
          ),
        ),
        if (step.value != .done)
          _Bar(
            step: step.value,
            draft: draft,
            isBusy: isBusy.value,
            canContinue: controller.canLeave(step.value),
            error: error.value,
            onTopUp: refusal.value == .insufficientFunds ? topUp : null,
            onBack: () => goTo(_previous(step.value)),
            onCancel: () => Navigator.of(context).pop(created.value?.id),
            onNext: () => goTo(_next(step.value)),
            onSubmit: submit,
          ),
      ],
    );

    // Locked while it posts: Escape and a tap on the barrier both go through
    // `maybePop`, and a dialog that closes on either mid-call leaves the
    // organizer not knowing whether their money was taken.
    return PopScope(
      canPop: !isBusy.value,
      child: Dialog(
        backgroundColor: Palette.navy1,
        insetPadding: const EdgeInsets.all(24),
        shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940, maxHeight: 720),
          child: AdaptiveArea(
            at: Breakpoints.phone,
            // The mockup collapses the 240px rail into a horizontal strip of
            // steps at 720. Without this the dialog kept a fixed rail inside a
            // Row at any width: on a 390px phone, after the inset and the step
            // padding, the form itself was left about fifty pixels.
            narrow: (_) => Column(
              crossAxisAlignment: .stretch,
              children: [
                _Rail(current: step.value, draft: draft, isCompact: true),
                Expanded(child: body()),
              ],
            ),
            wide: (_) => Row(
              crossAxisAlignment: .stretch,
              children: [
                _Rail(current: step.value, draft: draft),
                Expanded(child: body()),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static TournamentWizardStep _next(TournamentWizardStep step) =>
      TournamentWizardStep.values[step.index + 1];

  static TournamentWizardStep _previous(TournamentWizardStep step) =>
      TournamentWizardStep.values[step.index - 1];
}

class _StepBody extends StatelessWidget {
  const _StepBody({required this.step});

  final TournamentWizardStep step;

  @override
  Widget build(BuildContext context) {
    return switch (step) {
      .format => const WizardFormatStep(),
      .prizes => const WizardPrizesStep(),
      .sponsorship => const WizardSponsorStep(),
      .rules => const WizardRulesStep(),
      .review => const WizardReviewStep(),
      .done => const SizedBox.shrink(),
    };
  }
}

/// The rail's caption for a step.
extension on TournamentWizardStep {
  String label(BuildContext context) {
    final t = context.t.tournaments.wizard.steps;

    return switch (this) {
      .format => t.format,
      .prizes => t.prizes,
      .sponsorship => t.sponsorship,
      .rules => t.rules,
      .review => t.review,
      // Not a rung: the created screen replaces the wizard rather than
      // joining its sequence, and the rail never lists it.
      .done => '',
    };
  }
}

class _Rail extends StatelessWidget {
  const _Rail({
    required this.current,
    required this.draft,
    this.isCompact = false,
  });

  final TournamentWizardStep current;

  /// Read for the sponsor: once one is attached, its rung is painted in the
  /// brand's accent, so the rail says "this event is sponsored" from any step.
  final TournamentDraft draft;

  /// A horizontal strip of steps instead of a column, for a narrow window.
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard;

    final sponsorAccentTone = draft.sponsorName != null
        ? sponsorAccent(draft.sponsorAccent)
        : null;

    final railSteps = TournamentWizardStep.values
        .where((step) => step != .done)
        .indexed
        .map(
          (entry) => _RailStep(
            index: entry.$1,
            label: entry.$2.label(context),
            isCurrent: entry.$2 == current,
            isDone: entry.$2.index < current.index,
            // The design marks the sponsorship frame as the one that is new
            // and optional; it is also the only step a brand can claim.
            isOptional: entry.$2 == .sponsorship,
            accent: entry.$2 == .sponsorship ? sponsorAccentTone : null,
            isCompact: isCompact,
          ),
        );

    if (isCompact) {
      // The wordmark and the footnote go, as they do in the mockup — on a phone
      // the strip has to be steps and nothing else.
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: const BoxDecoration(
          color: Palette.navy2,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SingleChildScrollView(
          scrollDirection: .horizontal,
          child: Row(children: railSteps.toList()),
        ),
      );
    }

    return Container(
      width: 240,
      padding: const EdgeInsets.all(22),
      decoration: const BoxDecoration(
        color: Palette.navy2,
        borderRadius: BorderRadius.horizontal(left: Radius.circular(20)),
      ),
      // The head and the steps scroll on a short window instead of
      // overflowing; the footnote stays pinned to the bottom.
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  const MainLogo(),
                  const SizedBox(height: 10),
                  Text(t.brandSub, style: AppText.h3),
                  const SizedBox(height: 22),
                  ...railSteps,
                ],
              ),
            ),
          ),
          Text(t.foot, style: AppText.captionFaint),
        ],
      ),
    );
  }
}

class _RailStep extends StatelessWidget {
  const _RailStep({
    required this.index,
    required this.label,
    required this.isCurrent,
    required this.isDone,
    this.isOptional = false,
    this.accent,
    this.isCompact = false,
  });

  final int index;
  final String label;
  final bool isCurrent;
  final bool isDone;

  /// Marked with the design's ◆ and captioned "optional": a step that is not
  /// a gate, so an organizer with no brand can see that from the rail alone.
  final bool isOptional;

  /// A brand's colour for the ring, the fill and the number instead of the
  /// current-yellow / done-green / upcoming-grey, once a sponsor is attached.
  final Color? accent;

  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final accent = this.accent;

    final color =
        accent ??
        (isCurrent
            ? Palette.yellow
            : isDone
            ? Palette.green
            : Palette.inkFaint);

    // The rail is navy, and a brand may bring a navy of its own: painted on
    // ours its number is a shape, not a digit. The ring's wash keeps the
    // brand; the number and the marker take whatever ink reads on it.
    final ink = accent == null ? color : accentInkOn(accent, Palette.navy2);
    final marker = accent == null ? Palette.inkDim : ink;

    // In the strip only the step you are on is named — five labels in a row
    // do not fit a phone, and the numbers carry the sequence. The ◆ is not a
    // label: it stays, so the rung reads as optional from any step.
    final isLabelled = !isCompact || isCurrent;

    final rung = Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: .center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.16),
            shape: .circle,
          ),
          child: isDone
              ? Icon(Icons.check_rounded, size: 13, color: ink)
              : Text('${index + 1}', style: AppText.badge.copyWith(color: ink)),
        ),
        const SizedBox(width: 10),
        if (isOptional) ...[
          Text('◆', style: AppText.badge.copyWith(color: marker)),
          if (isLabelled) const SizedBox(width: 6),
        ],
        if (isLabelled)
          Text(
            label,
            style: AppText.captionStrong.copyWith(
              color: isCurrent ? Palette.ink : Palette.inkDim,
            ),
          ),
      ],
    );

    if (isCompact) {
      return Padding(padding: const EdgeInsets.only(right: 16), child: rung);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          rung,
          // Under the label rather than beside it: the rail is 240 wide, and
          // "Sponsorship" with its marker and this caption on one line is not.
          if (isOptional)
            Padding(
              padding: const EdgeInsets.only(left: 32, top: 2),
              child: Text(
                context.t.tournaments.wizard.steps.optional,
                style: AppText.captionFaint,
              ),
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.step,
    required this.draft,
    required this.isBusy,
    required this.canContinue,
    required this.onBack,
    required this.onCancel,
    required this.onNext,
    required this.onSubmit,
    this.error,
    this.onTopUp,
  });

  final TournamentWizardStep step;
  final TournamentDraft draft;
  final bool isBusy;
  final bool canContinue;

  /// Why the last attempt to create was refused, said above the buttons on
  /// the review step — inline, not in a snackbar, so it is still there when
  /// the organizer has read it and is looking for what to change.
  final String? error;

  /// Set when the refusal is one a deposit fixes: the sentence gets a button.
  final VoidCallback? onTopUp;

  final VoidCallback onBack;
  final VoidCallback onCancel;
  final VoidCallback onNext;
  final VoidCallback onSubmit;

  /// Below this the footer stacks. A phone cannot seat Back, two split
  /// figures and "Create & deposit 1,350" on one line, and a footer that
  /// overflows is one that hides the amount it exists to show.
  static const double _stackBelow = 500;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard;
    final isLast = step == .review;
    final deposit = draft.deposit;
    final sponsorDeposit = draft.sponsorDeposit;

    // The split: one figure per payer, so the single number on the CTA never
    // hides who is charged for which part of it.
    final figures = <Widget>[
      if (isLast && deposit > 0)
        _Figure(label: t.review.youWillDeposit, amount: deposit),
      if (isLast && sponsorDeposit > 0)
        _Figure(
          label: t.review.brandAdds(brand: draft.sponsorName ?? ''),
          amount: sponsorDeposit,
        ),
      if (isLast && draft.prizeModel == .paidEntry)
        Text(t.review.noDeposit, style: AppText.captionFaint),
    ];

    final error = this.error;

    final buttons = LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < _stackBelow) {
          return Column(
            crossAxisAlignment: .stretch,
            children: [
              if (figures.isNotEmpty) ...[
                Wrap(
                  crossAxisAlignment: .center,
                  spacing: 14,
                  runSpacing: 4,
                  children: figures,
                ),
                const SizedBox(height: 12),
              ],
              _CreateButton(
                step: step,
                draft: draft,
                isEnabled: canContinue,
                isBusy: isBusy,
                isExpanded: true,
                onNext: onNext,
                onSubmit: onSubmit,
              ),
              const SizedBox(height: 8),
              _BackButton(
                step: step,
                isEnabled: !isBusy,
                isExpanded: true,
                onBack: onBack,
                onCancel: onCancel,
              ),
            ],
          );
        }

        return Row(
          children: [
            _BackButton(
              step: step,
              isEnabled: !isBusy,
              onBack: onBack,
              onCancel: onCancel,
            ),
            // Back keeps its width and the rest is the figures' and the CTA's
            // to share, flush right. Both take only what they need, so with
            // room to spare the gap falls to their left and the footer reads
            // as it is drawn. Squeezed, each yields on its own terms: wrapped,
            // not spaced, the figures are the part that may take a second
            // line, and the CTA gives up words before it gives up its figure.
            //
            // Shares, not leftovers: a CTA sized before the figures were
            // considered took the whole line at the widest labels and left
            // them a slot narrower than an amount, which put the amount off
            // the footer's right edge (EG-406).
            Expanded(
              child: Row(
                mainAxisAlignment: .end,
                children: [
                  Flexible(
                    child: Wrap(
                      alignment: .end,
                      crossAxisAlignment: .center,
                      spacing: 14,
                      runSpacing: 4,
                      children: figures,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Flexible(
                    child: _CreateButton(
                      step: step,
                      draft: draft,
                      isEnabled: canContinue,
                      isBusy: isBusy,
                      onNext: onNext,
                      onSubmit: onSubmit,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          if (isLast && error != null) ...[
            _Refusal(text: error, onTopUp: onTopUp),
            const SizedBox(height: 12),
          ],
          buttons,
        ],
      ),
    );
  }
}

/// Cancel on the first step, Back on every other — and neither while the
/// wizard is posting, when leaving the step would lose the answer.
class _BackButton extends StatelessWidget {
  const _BackButton({
    required this.step,
    required this.onBack,
    required this.onCancel,
    this.isEnabled = true,
    this.isExpanded = false,
  });

  final TournamentWizardStep step;
  final VoidCallback onBack;
  final VoidCallback onCancel;
  final bool isEnabled;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard;
    final isFirst = step == .format;

    return GhostButton(
      onPressed: !isEnabled
          ? null
          : isFirst
          ? onCancel
          : onBack,
      expand: isExpanded,
      child: Text(isFirst ? t.cancel : t.back),
    );
  }
}

/// Continue on every step but the last. There it creates, naming the one
/// figure creating locks in escrow across both holds — when there is one.
class _CreateButton extends StatelessWidget {
  const _CreateButton({
    required this.step,
    required this.draft,
    required this.isEnabled,
    required this.onNext,
    required this.onSubmit,
    this.isBusy = false,
    this.isExpanded = false,
  });

  final TournamentWizardStep step;
  final TournamentDraft draft;
  final bool isEnabled;
  final VoidCallback onNext;
  final VoidCallback onSubmit;

  /// Posting: a spinner where the label was. Not dimmed as a disabled button
  /// is — a dimmed spinner reads as a button that cannot be pressed rather
  /// than one that is working — and the tap is a no-op while the call is out.
  /// A screen reader is told the same in its own terms: still the button's
  /// name, and disabled for now.
  final bool isBusy;

  final bool isExpanded;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.wizard;
    final isLast = step == .review;
    final escrowTotal = draft.escrowTotal;

    final label = switch (step) {
      .review when escrowTotal > 0 => Row(
        mainAxisSize: .min,
        mainAxisAlignment: .center,
        children: [
          // The words yield before the figure does: a clipped amount is a
          // wrong amount.
          Flexible(child: Text(t.review.createAndDeposit, overflow: .ellipsis)),
          const SizedBox(width: 6),
          // Grouped, as the design writes it — the one place in the wizard
          // a thousands separator appears.
          CoinAmount(
            amount: formatCoinAmountGrouped(escrowTotal),
            size: 13,
            color: Palette.onPrimary,
          ),
        ],
      ),
      .review => Text(t.review.createFree),
      _ => Text(t.continueLabel),
    };

    return GoldButton(
      onPressed: !isEnabled
          ? null
          : isLast
          ? onSubmit
          : onNext,
      expand: isExpanded,
      child: isBusy
          ? Semantics(
              enabled: false,
              child: Stack(
                alignment: .center,
                children: [
                  // The label stays, unseen but still named, so the button
                  // keeps its width — a button that shrinks to a spinner
                  // shifts the whole footer — and keeps its name: a fully
                  // transparent label drops out of the semantics tree unless
                  // told otherwise.
                  Opacity(
                    opacity: 0,
                    alwaysIncludeSemantics: true,
                    child: label,
                  ),
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Palette.onPrimary,
                    ),
                  ),
                ],
              ),
            )
          : label,
    );
  }
}

/// One half of the split: who pays, and how much.
class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.amount});

  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        // Squeezed, the label loses its tail and still reads; the amount
        // must not.
        Flexible(
          child: Text(label, style: AppText.captionFaint, overflow: .ellipsis),
        ),
        const SizedBox(width: 8),
        CoinAmount(amount: formatMoney(amount), size: 13),
      ],
    );
  }
}

/// The refusal in the footer, and — when a deposit is the fix — the way to it.
class _Refusal extends StatelessWidget {
  const _Refusal({required this.text, required this.onTopUp});

  final String text;
  final VoidCallback? onTopUp;

  @override
  Widget build(BuildContext context) {
    final onTopUp = this.onTopUp;
    final sentence = Text(
      key: E2eKeys.wizardRefusal,
      text,
      style: AppText.caption.copyWith(color: Palette.red),
    );

    if (onTopUp == null) return sentence;

    return Wrap(
      crossAxisAlignment: .center,
      spacing: 12,
      runSpacing: 6,
      children: [
        sentence,
        GhostButton(
          onPressed: onTopUp,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(context.t.tournaments.wizard.review.topUp),
        ),
      ],
    );
  }
}
