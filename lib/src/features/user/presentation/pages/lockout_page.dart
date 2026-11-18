import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/support_contact.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/enums/account_lock_kind.dart';
import 'package:playchess2earn/src/features/user/presentation/dialogs/fair_play_rules_dialog.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/panelist_row.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/case_game_row.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/lockout_shell.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';
import 'package:url_launcher/url_launcher.dart';

/// What a locked player sees instead of the app (the mockup's `FpbLockout`):
/// why the account is locked, for how long, where their money stands, and the
/// way out.
///
/// Mounted by the router's `LockGate` in place of every non-auth route, so it
/// brings its own chrome (brand bar + Log out). It links to exactly what the
/// gate lets through: the appeal, the case's game, and — unless the lock is a
/// BAN — the withdrawal form and the wallet history.
///
/// The lock's kind (EG-782) decides the wallet: a FREEZE says it stays open
/// and links to the history, a BAN says it is closed, drops the money card's
/// withdrawal and names the address to write to. A lock without a kind (a
/// server that predates it, which lets every lock withdraw) reads as before.
class LockoutPage extends ConsumerWidget {
  const LockoutPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = ref.watch(currentUserProvider).value?.lock;

    // The gate only mounts this page when a lock stands; a null here means the
    // session settled to unlocked mid-frame, and the gate is about to swap us
    // out anyway.
    if (lock == null) return const LockoutShell(children: []);

    final kind = lock.kind;

    return LockoutShell(
      key: E2eKeys.lockout,
      children: [
        _Hero(lock: lock),
        const SizedBox(height: 14),
        if (kind != null) ...[
          _KindNotice(kind: kind),
          const SizedBox(height: 14),
        ],
        if (lock.caseId != null) ...[
          _VerdictSection(caseId: lock.caseId!),
          const SizedBox(height: 14),
        ],
        if (kind != .ban) ...[
          _MoneyCard(caseId: lock.caseId),
          const SizedBox(height: 14),
        ],
        _ActionsCard(caseId: lock.caseId),
      ],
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
        _TermRow(lock: lock),
      ],
    );
  }
}

/// The lock term. Driven off the one nullable field: a null term is permanent
/// (red), a date is a term that lifts itself (amber).
class _TermRow extends StatelessWidget {
  const _TermRow({required this.lock});

  final AccountLock lock;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout;
    final until = lock.lockedUntil;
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
                    : t.lockedUntil(
                        date: DateFormat.yMMMd(appDateLocale).format(until),
                      ),
                style: AppText.captionStrong.copyWith(color: color),
              ),
            ],
          ),
        ),
        Text(
          isPermanent
              ? t.termCaptionPermanent
              : t.termCaptionTimed(days: _termDays(until)),
          style: AppText.captionMedium.copyWith(fontSize: 12.5),
        ),
      ],
    );
  }

  /// The term the verdict gave — days from the lock to the lift, whatever day
  /// of it today is. The caption reads "from the verdict", so counting from
  /// now would turn day ten of a thirty-day lock into a twenty-day one.
  /// Derived rather than hardcoded to "30": the term is a backend config knob.
  /// Rounded, so an hour of daylight saving cannot shave a day off.
  int _termDays(DateTime until) =>
      (until.difference(lock.lockedAt).inHours / 24).round();
}

/// What the lock leaves of the wallet, in plain words (EG-782).
///
/// A FREEZE: the wallet history and the withdrawal stay open, and the history
/// is one tap away (the withdrawal is the money card's, beside its figure). A
/// BAN: both are closed, and the one thing left is to write to the platform.
class _KindNotice extends StatelessWidget {
  const _KindNotice({required this.kind});

  final AccountLockKind kind;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.kind;
    final isBan = kind == .ban;
    final color = isBan ? Palette.red : Palette.green;

    return PfCard(
      title: isBan ? t.banTitle : t.freezeTitle,
      action: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
        decoration: BoxDecoration(
          color: isBan ? Palette.redFill16 : Palette.greenFill16,
          borderRadius: const BorderRadius.all(Radius.circular(999)),
        ),
        child: Text(
          (isBan ? t.banState : t.freezeState).toUpperCase(),
          style: AppText.statusLabel.copyWith(color: color),
        ),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(
            isBan ? t.banBody : t.freezeBody,
            style: AppText.bodyDim.copyWith(fontSize: 14, height: 1.6),
          ),
          if (isBan) ...[
            const SizedBox(height: 10),
            Text(
              t.banContact(email: accountInfoEmail),
              style: AppText.caption.copyWith(fontSize: 13, height: 1.55),
            ),
          ],
          const SizedBox(height: 14),
          Align(
            alignment: .centerLeft,
            child: isBan
                ? GhostButton(
                    key: E2eKeys.lockoutContact,
                    onPressed: () => unawaited(
                      launchUrl(
                        Uri(
                          scheme: 'mailto',
                          path: accountInfoEmail,
                          queryParameters: {'subject': t.contactSubject},
                        ),
                        mode: .externalApplication,
                      ),
                    ),
                    child: Text(
                      t.contactCta(email: accountInfoEmail),
                      style: AppText.actionStrong,
                    ),
                  )
                // `go`, not `push`, as the withdrawal: the gate draws the
                // history over the lockout.
                : GhostButton(
                    key: E2eKeys.lockoutHistory,
                    onPressed: () => const WalletHistoryRoute().go(context),
                    child: Text(t.historyCta, style: AppText.actionStrong),
                  ),
          ),
        ],
      ),
    );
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
                  date: DateFormat.yMMMd(
                    appDateLocale,
                  ).add_Hm().format(resolved.resolvedAt),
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
                vote: p.vote,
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

/// The evidence the panel reviewed, verbatim, and the case's game.
///
/// This is what the mockup's three-row flagged-games table becomes. A case
/// carries at most ONE game, so the table is one row — who was played, at
/// what clock, for what stake, and a Replay — and it has no engine-match
/// column: no per-game percentage is recorded, and the sentence the detector
/// does record ("Average engine match 96% across 4 recent rated games") is
/// shown as the aggregate it honestly is. The auto-detector that opens engine
/// cases often links no game at all; then there is no row.
class _Evidence extends StatelessWidget {
  const _Evidence({required this.resolved});

  final TribunalResolvedCase resolved;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.happened;
    final evidence = resolved.evidence;
    final gameId = resolved.gameId;
    final game = resolved.game;

    if (evidence == null && gameId == null && game == null) {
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
          ?switch ((game, gameId)) {
            (final caseGame?, _) => Padding(
              padding: const EdgeInsets.only(top: 10),
              child: CaseGameRow(
                game: caseGame,
                replayKey: E2eKeys.lockoutReplay,
              ),
            ),
            // A backend that sends the id without the row: the reference
            // alone, and no link promising more than it can show.
            (null, final id?) => Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                t.flaggedGame(id: id),
                style: AppText.captionStrong.copyWith(color: Palette.inkDim),
              ),
            ),
            _ => null,
          },
        ],
      ),
    );
  }
}

/// The case's game as the mockup's `fpb-game` row: which game, who, at what
/// clock, for what stake — and a way to look at it.
///
/// Replay opens the game's own page on the case's round. The lock gate lets
/// that page through: it shows a board and seats nobody, and the server
/// refuses a locked account anything more.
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

/// Where the locked player's money stands (the mockup's `FpbMoneyCard`), in
/// real figures.
///
/// Two rows, not the mockup's three. The ledger has `available` and `pending`,
/// and "which of your dollars are deposits and which are clean winnings" is not
/// a question it answers — so those merge into the one figure that matters:
/// what is the player's to withdraw, now, which is the available balance.
///
/// The other row is what the case took, and it is not frozen, held or pending:
/// it was taken at the verdict and paid to the opponent. An appeal that wins
/// gets it back from the platform. The figure is the refund record's, carried
/// by the appeal state; a case that took nothing has no row.
class _MoneyCard extends ConsumerWidget {
  const _MoneyCard({required this.caseId});

  final int? caseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout.money;
    final available = ref.watch(walletBalanceProvider).value?.availableUsd;
    final id = caseId;

    final taken = id == null
        ? null
        : ref.watch(appealStateProvider(id)).value?.clawedBack;

    return PfCard(
      title: t.title,
      action: switch (available) {
        final amount? => Text(
          t.available(amount: amount.toStringAsFixed(2)),
          style: AppText.captionStrong.copyWith(color: Palette.inkDim),
        ),
        null => null,
      },
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _MoneyRow(
            label: t.withdrawLabel,
            state: t.free,
            note: t.withdrawNote,
            amount: available,
            // Never disabled and never hidden while the balance loads: the
            // way to one's own money is the last thing a lock may take away.
            // `go`, not `push`: the gate draws the form over the lockout, and
            // a page pushed under it would be drawn there too.
            action: GhostButton(
              key: E2eKeys.lockoutWithdraw,
              onPressed: () => const WalletWithdrawRoute().go(context),
              child: Text(switch (available) {
                final amount? => t.withdrawCta(
                  amount: amount.toStringAsFixed(2),
                ),
                null => t.withdrawCtaPlain,
              }, style: AppText.actionStrong),
            ),
          ),
          if (taken != null)
            _MoneyRow(
              label: t.takenLabel,
              state: t.takenState,
              note: t.takenNote,
              amount: taken,
              isTaken: true,
            ),
          const SizedBox(height: 4),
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
    required this.state,
    required this.note,
    required this.amount,
    this.action,
    this.isTaken = false,
  });

  final String label;
  final String state;
  final String note;

  /// Null while the balance loads: no figure rather than a made-up one.
  final double? amount;
  final Widget? action;
  final bool isTaken;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.lockout.money;
    final color = isTaken ? Palette.red : Palette.green;
    final value = amount;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(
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
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isTaken
                                ? Palette.redFill16
                                : Palette.greenFill16,
                            borderRadius: const BorderRadius.all(
                              Radius.circular(999),
                            ),
                          ),
                          child: Text(
                            state.toUpperCase(),
                            style: AppText.statusLabel.copyWith(color: color),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      note,
                      style: AppText.caption.copyWith(
                        fontSize: 12.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 12),
                Text(
                  t.amount(amount: value.toStringAsFixed(2)),
                  style: AppText.bodyStrong.copyWith(fontSize: 15),
                ),
              ],
            ],
          ),
          if (action != null) ...[const SizedBox(height: 10), action!],
        ],
      ),
    );
  }
}

/// "What you can do now" — two rows, not the mockup's three: the mockup's
/// "Withdraw your available money" lives on the money card, next to the figure
/// it withdraws.
class _ActionsCard extends StatelessWidget {
  const _ActionsCard({required this.caseId});

  /// The case the lock points at, or null for a lock with no case on it.
  final int? caseId;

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
            action: _AppealAction(caseId: caseId),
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

/// The appeal call to action, which changes wording once an appeal exists: the
/// same page then reads as a status screen rather than a form, so promising "an
/// appeal" a second time would be a lie.
///
/// A lock with no case id has nothing to appeal — the button leads to the
/// appeal screen anyway, which says so honestly rather than dead-ending here.
/// Never disabled: a locked player must always have somewhere to go.
class _AppealAction extends ConsumerWidget {
  const _AppealAction({required this.caseId});

  final int? caseId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.lockout.actions;
    final id = caseId;

    // `.value` rather than `.when`: while the appeal state resolves (or if it
    // fails) the button still works and still reads "Submit an appeal" — the
    // screen it opens is the authority on which of the two it really is.
    final hasAppeal =
        id != null &&
        (ref.watch(appealStateProvider(id)).value?.hasAppeal ?? false);

    return GoldButton(
      key: E2eKeys.appealEntry,
      onPressed: () => const AppealRoute().go(context),
      child: Text(
        hasAppeal ? t.appealStatusCta : t.appealCta,
        style: AppText.actionStrong,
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
          if (constraints.isNarrowerThan(Breakpoints.smallPhone)) {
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
