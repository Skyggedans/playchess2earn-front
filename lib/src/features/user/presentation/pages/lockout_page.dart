import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/integration/auth_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/presentation/dialogs/fair_play_rules_dialog.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/panelist_row.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_card.dart';

/// What a locked player sees instead of the app (the mockup's `FpbLockout`):
/// why the account is locked, for how long, where their money stands, and the
/// way out.
///
/// Mounted by the router's `LockGate` in place of every non-auth route, so it
/// brings its own chrome (brand bar + Log out) and links nowhere — anywhere it
/// could navigate to is replaced by this page.
class LockoutPage extends ConsumerWidget {
  const LockoutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = ref.watch(currentUserProvider).value?.lock;

    // The gate only mounts this page when a lock stands; a null here means the
    // session settled to unlocked mid-frame, and the gate is about to swap us
    // out anyway.
    if (lock == null) return const _LockoutShell(children: []);

    return _LockoutShell(
      children: [
        _Hero(lock: lock),
        const SizedBox(height: 14),
        if (lock.caseId != null) ...[
          _VerdictSection(caseId: lock.caseId!),
          const SizedBox(height: 14),
        ],
        const _MoneyCard(),
        const SizedBox(height: 14),
        const _ActionsCard(),
      ],
    );
  }
}

/// The page frame (the mockup's `FpbShell`): brand bar with a Log out button
/// over a 760px-wide single column. Modelled on the auth pages' scaffold — not
/// imported from it, since that one hardcodes the auth rail and legal note.
class _LockoutShell extends ConsumerWidget {
  const _LockoutShell({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: Palette.navy1,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 60),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    Row(
                      children: [
                        const MainLogo(),
                        const Spacer(),
                        GhostButton(
                          onPressed: () => signOutCurrentUserFromWidget(ref),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 9,
                          ),
                          child: Text(
                            context.t.user.lockout.logOut,
                            style: AppText.captionStrong,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),
                    ...children,
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.lock});

  final AccountLock lock;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout;

    return Column(
      children: [
        Container(
          width: 74,
          height: 74,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Palette.redFill16,
            shape: .circle,
            border: Border.all(color: Palette.red.withValues(alpha: 0.35)),
          ),
          child: const Icon(Icons.lock_outline, size: 32, color: Palette.red),
        ),
        const SizedBox(height: 18),
        Text(
          t.title,
          textAlign: .center,
          style: AppText.display.copyWith(fontSize: 34),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: Text(
            t.sub,
            textAlign: .center,
            style: AppText.bodyDim.copyWith(fontSize: 14.5, height: 1.6),
          ),
        ),
        const SizedBox(height: 18),
        _TermRow(lockedUntil: lock.lockedUntil),
      ],
    );
  }
}

/// The lock term. Driven entirely off the one nullable field: a null term is
/// permanent (red), a date is a countdown that lifts itself (amber).
class _TermRow extends StatelessWidget {
  const _TermRow({required this.lockedUntil});

  final DateTime? lockedUntil;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout;
    final until = lockedUntil;
    final isPermanent = until == null;

    final color = isPermanent ? Palette.red : const Color(0xFFF0A13B);

    return Wrap(
      alignment: .center,
      crossAxisAlignment: .center,
      spacing: 12,
      runSpacing: 8,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.13),
            borderRadius: const BorderRadius.all(Radius.circular(999)),
            border: Border.all(color: color.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              Icon(Icons.schedule, size: 13, color: color),
              const SizedBox(width: 7),
              Text(
                isPermanent
                    ? t.lockedPermanently
                    : t.lockedUntil(date: DateFormat.yMMMd().format(until)),
                style: AppText.captionStrong.copyWith(color: color),
              ),
            ],
          ),
        ),
        Text(
          isPermanent
              ? t.termCaptionPermanent
              : t.termCaptionTimed(days: _daysFrom(until)),
          style: AppText.captionMedium.copyWith(fontSize: 12.5),
        ),
      ],
    );
  }

  /// The term as the player experiences it — days from now to the lift, floored
  /// at zero. Derived rather than hardcoded to "30": the term is a backend
  /// config knob, and this must not claim a number the date contradicts.
  int _daysFrom(DateTime until) {
    final days = until.difference(DateTime.now()).inDays;

    return days < 0 ? 0 : days;
  }
}

/// "What happened" — the verdict, in plain words, with the full panel one click
/// away. Every field is real Tribunal data from the public archive: the same
/// payload the Tribunal tab renders.
class _VerdictSection extends ConsumerWidget {
  const _VerdictSection({required this.caseId});

  final int caseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout.happened;

    return ref
        .watch(archivedCaseProvider(caseId))
        .when(
          data: (resolved) => _VerdictCard(resolved: resolved),
          loading: () => PfCard(title: t.title, child: const PfCardSpinner()),
          // The shell still renders: someone whose case row vanished must
          // nonetheless be told that they are locked.
          error: (_, _) => PfCard(title: t.title, child: PfMuted(t.cantLoad)),
        );
  }
}

class _VerdictCard extends HookWidget {
  const _VerdictCard({required this.resolved});

  final TribunalResolvedCase resolved;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.happened;
    final isExpanded = useState(false);
    final typeKey = resolved.type.name;

    return PfCard(
      title: t.title,
      // Plain text, not a link: the lockout replaces every route, so a link to
      // the archive would dead-end.
      action: Text(
        t.caseRef(id: resolved.id),
        style: AppText.captionStrong.copyWith(color: Palette.inkDim),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Wrap(
            crossAxisAlignment: .center,
            spacing: 10,
            runSpacing: 6,
            children: [
              Text(
                t.human[typeKey] ?? resolved.title,
                style: AppText.bodyStrong.copyWith(fontSize: 14.5),
              ),
              _ConfirmedBadge(agree: resolved.agree, total: resolved.total),
              Text(
                t.decided(
                  date: DateFormat.yMMMd().add_Hm().format(resolved.resolvedAt),
                ),
                style: AppText.captionMedium.copyWith(fontSize: 12.5),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ?switch (t.plain[typeKey]) {
            final plain? => Text(
              plain,
              style: AppText.bodyDim.copyWith(fontSize: 14, height: 1.6),
            ),
            _ => null,
          },
          const SizedBox(height: 14),
          _Evidence(resolved: resolved),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => isExpanded.value = !isExpanded.value,
            child: Row(
              mainAxisSize: .min,
              children: [
                // Flexible, or the Row lays the label out unbounded and the
                // (long) expanded/collapsed copy runs past the card edge.
                Flexible(
                  child: Text(
                    isExpanded.value ? t.expandHide : t.expandShow,
                    style: AppText.captionStrong.copyWith(
                      color: Palette.yellow,
                    ),
                  ),
                ),
                Icon(
                  isExpanded.value ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: Palette.yellow,
                ),
              ],
            ),
          ),
          if (isExpanded.value) ...[
            const SizedBox(height: 10),
            for (final p in resolved.panel)
              PanelistRow(
                nickname: p.nickname,
                accuracyPct: p.accuracyPct,
                isGuilty: p.vote == .guilty,
                rationale: p.rationale,
              ),
          ],
          const SizedBox(height: 14),
          Text(
            t.archiveNote,
            style: AppText.captionFaint.copyWith(fontSize: 12.5, height: 1.55),
          ),
        ],
      ),
    );
  }
}

/// The evidence the panel reviewed, verbatim.
///
/// This is what the mockup's three-row flagged-games table becomes. That table
/// cannot be sourced: a case carries at most ONE game id and no engine-match
/// percentage, and the auto-detector that opens engine cases links no game at
/// all. What it does record is a sentence — "Average engine match 96% across 4
/// recent rated games" — which carries the same two facts as the aggregate it
/// honestly is. Inventing the rest on the one screen that must not be wrong
/// would be worse than showing less.
class _Evidence extends StatelessWidget {
  const _Evidence({required this.resolved});

  final TribunalResolvedCase resolved;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.happened;
    final evidence = resolved.evidence;
    final gameId = resolved.gameId;

    if (evidence == null && gameId == null) {
      return Text(
        t.evidenceNone,
        style: AppText.captionFaint.copyWith(fontSize: 12.5, height: 1.55),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(
            t.evidenceTitle,
            style: AppText.captionFaint.copyWith(fontSize: 11.5),
          ),
          if (evidence != null) ...[
            const SizedBox(height: 6),
            Text(
              evidence,
              style: AppText.body.copyWith(fontSize: 13.5, height: 1.5),
            ),
          ],
          if (gameId != null) ...[
            const SizedBox(height: 8),
            Text(
              t.flaggedGame(id: gameId),
              style: AppText.captionStrong.copyWith(color: Palette.inkDim),
            ),
          ],
        ],
      ),
    );
  }
}

class _ConfirmedBadge extends StatelessWidget {
  const _ConfirmedBadge({required this.agree, required this.total});

  final int agree;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: const BoxDecoration(
        color: Palette.redFill16,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        context.t.user.lockout.happened
            .confirmed(agree: agree, total: total)
            .toUpperCase(),
        style: AppText.statusLabel.copyWith(color: Palette.red),
      ),
    );
  }
}

/// The lock's money policy, in plain words (the mockup's `FpbMoneyCard`), minus
/// every number.
///
/// Static copy, because there is NO wallet: `MoneyService` on the backend is a
/// stub whose balance check returns a hardcoded true and whose reserve bodies
/// are empty. Every figure in the mockup (total 86.50 · available 69.50 · frozen
/// 17.00) is a fixture, and rendering invented numbers about a player's real
/// money on the one screen whose job is telling them where their money is would
/// be a worse lie than any missing feature. So this states the RULE for each
/// bucket and shows NO amounts: no header total, no per-row figure, no withdraw
/// button.
///
/// TODO(wallet): render real per-bucket balances once a money module exists.
/// The copy keys already exist and do not change.
class _MoneyCard extends StatelessWidget {
  const _MoneyCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.money;

    return PfCard(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _MoneyRow(
            label: t.depositsLabel,
            note: t.depositsNote,
            isFrozen: false,
          ),
          _MoneyRow(label: t.cleanLabel, note: t.cleanNote, isFrozen: false),
          _MoneyRow(label: t.flaggedLabel, note: t.flaggedNote, isFrozen: true),
          const SizedBox(height: 12),
          Text(
            t.closingNote,
            style: AppText.captionFaint.copyWith(fontSize: 12.5, height: 1.55),
          ),
        ],
      ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.label,
    required this.note,
    required this.isFrozen,
  });

  final String label;
  final String note;
  final bool isFrozen;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.money;
    final color = isFrozen ? Palette.red : Palette.green;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Wrap(
            crossAxisAlignment: .center,
            spacing: 10,
            runSpacing: 4,
            children: [
              Text(label, style: AppText.bodyStrong),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
                decoration: BoxDecoration(
                  color: isFrozen ? Palette.redFill16 : Palette.greenFill16,
                  borderRadius: const BorderRadius.all(Radius.circular(999)),
                ),
                child: Text(
                  (isFrozen ? t.frozen : t.free).toUpperCase(),
                  style: AppText.statusLabel.copyWith(color: color),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            note,
            style: AppText.caption.copyWith(fontSize: 12.5, height: 1.5),
          ),
        ],
      ),
    );
  }
}

/// "What you can do now" — two rows, not the mockup's three.
///
/// The mockup's "Withdraw your available money" row is dropped rather than
/// greyed out: there is no wallet, so the button would do nothing, and a dead
/// withdraw affordance on a ban screen implies a wallet that does not exist. The
/// promise it carried ("a lock never traps what's yours") already lives in the
/// money card's copy.
class _ActionsCard extends StatelessWidget {
  const _ActionsCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.actions;

    return PfCard(
      title: t.title,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _ActionRow(
            title: t.appealTitle,
            body: t.appealBody,
            // TODO(appeal): wire to the appeal flow (the mockup's FpbAppeal ->
            // FpbStatus -> decision screens) — a separate task. Deliberately
            // disabled rather than routed to the Tribunal tab: the lockout
            // replaces every page, so that link would be a dead end.
            action: GoldButton(
              onPressed: null,
              child: Text(t.appealCta, style: AppText.actionStrong),
            ),
          ),
          _ActionRow(
            title: t.rulesTitle,
            body: t.rulesBody,
            isLast: true,
            action: GhostButton(
              onPressed: () => showDialog<void>(
                context: context,
                builder: (_) => const FairPlayRulesDialog(),
              ),
              child: Text(t.rulesCta, style: AppText.actionStrong),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.title,
    required this.body,
    required this.action,
    this.isLast = false,
  });

  final String title;
  final String body;
  final Widget action;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(title, style: AppText.bodyStrong.copyWith(fontSize: 14.5)),
        const SizedBox(height: 4),
        Text(body, style: AppText.caption.copyWith(fontSize: 13, height: 1.55)),
      ],
    );

    return Container(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 15),
      decoration: isLast
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: Palette.line)),
            ),
      margin: EdgeInsets.only(bottom: isLast ? 0 : 15),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // Below the mockup's phone breakpoint the row stacks and the button
          // goes full-width, rather than squeezing the copy to a sliver.
          if (constraints.maxWidth < 520) {
            return Column(
              crossAxisAlignment: .stretch,
              children: [content, const SizedBox(height: 10), action],
            );
          }

          return Row(
            children: [
              Expanded(child: content),
              const SizedBox(width: 18),
              action,
            ],
          );
        },
      ),
    );
  }
}
