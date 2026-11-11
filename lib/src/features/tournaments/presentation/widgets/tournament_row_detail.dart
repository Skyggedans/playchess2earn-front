import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// The panel a schedule row expands into: when it starts, how it is played,
/// what it pays, what it takes to enter — and the way in.
///
/// Join enters the event from here when nothing stands between the viewer and
/// it: a session, a free entry, a start still ahead. Everything else — a fee to
/// confirm, a verdict to read, a sign-in — lives on the tournament page, so
/// those cases, and an entry the server refuses, open it instead.
class TournamentRowDetail extends HookConsumerWidget {
  const TournamentRowDetail({
    super.key,
    required this._card,
    required this._onOpen,
  });

  final TournamentCard _card;
  final VoidCallback _onOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isBusy = useState(false);
    final isSignedIn = ref.watch(sessionAccessTokenProvider) != null;

    final canJoinHere =
        isSignedIn && _card.status == .scheduled && _card.entryFee == 0;

    Future<void> join() async {
      isBusy.value = true;

      try {
        await ref
            .read(joinTournamentUseCaseProvider)
            .call(tournamentId: _card.id);

        // The row's crown and its count are the server's to say.
        ref.invalidate(tournamentScheduleProvider);
      } catch (_) {
        if (context.mounted) _onOpen();
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    final VoidCallback? onJoin = switch (canJoinHere) {
      true when isBusy.value => null,
      true => join,
      false => _onOpen,
    };

    return AdaptiveArea(
      at: Breakpoints.phone,
      // On a phone the detail is the bottom of the card it opened from, not a
      // second card floating under it: no gap, square top corners, and buttons
      // across the full width.
      narrow: (context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: const BoxDecoration(
          color: Palette.navy2,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(14)),
        ),
        child: Column(
          crossAxisAlignment: .start,
          children: [
            _Facts(card: _card),
            const SizedBox(height: 16),
            _Actions(
              card: _card,
              isStretched: true,
              onJoin: onJoin,
              onOpen: _onOpen,
            ),
          ],
        ),
      ),
      wide: (context) => Container(
        margin: const EdgeInsets.only(left: 3, top: 2, bottom: 6),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: const BoxDecoration(
          color: Palette.navy2,
          borderRadius: AppRadii.brMd,
        ),
        // The mockup's grid: the facts on the left, the way in beside them,
        // where the row's own call to action already is.
        child: Row(
          children: [
            Expanded(child: _Facts(card: _card)),
            const SizedBox(width: 24),
            _Actions(
              card: _card,
              isStretched: false,
              onJoin: onJoin,
              onOpen: _onOpen,
            ),
          ],
        ),
      ),
    );
  }
}

/// Everything the panel says, above or beside its buttons.
class _Facts extends StatelessWidget {
  const _Facts({required this.card});

  final TournamentCard card;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments;
    final sponsor = card.sponsorName;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        if (sponsor != null) ...[
          _SponsorStrip(name: sponsor, slug: card.sponsorSlug),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 32,
          runSpacing: 14,
          crossAxisAlignment: .start,
          children: [
            if (!card.hasEnded) _Clock(card: card),
            _DetailColumn(
              title: t.detail.prizes,
              child: card.prizes.isEmpty
                  ? Text(t.prizeModel.freeNote, style: AppText.bodyDim)
                  : _Podium(prizes: card.prizes),
            ),
            _DetailColumn(
              title: t.detail.formatAndEntry,
              child: _EntryChips(card: card),
            ),
          ],
        ),
        if (!card.hasEnded) ...[
          const SizedBox(height: 14),
          Text(
            t.detail.howItWorks(
              duration: formatDuration(Duration(minutes: card.durationMins)),
            ),
            style: AppText.captionFaint,
          ),
        ],
      ],
    );
  }
}

/// How long until it starts, or until it ends once it is running.
///
/// A schedule row is fetched once and gets no frames, so the server's stamp is
/// carried forward by a local second hand — the same arrangement as the
/// tournament page's own clock.
class _Clock extends HookWidget {
  const _Clock({required this.card});

  final TournamentCard card;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.hero;
    final seconds = useState(0);

    useInterval(() => seconds.value++, const Duration(seconds: 1));

    useEffect(() {
      seconds.value = 0;

      return null;
    }, [card.serverNow]);

    final now = card.serverNow.add(Duration(seconds: seconds.value));

    final (label, value) = card.isRunningNow
        ? (t.endsIn, formatCountdown(card.endsAt.difference(now)))
        : (t.startsIn, formatLead(context, card.startsAt.difference(now)));

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(label.toUpperCase(), style: AppText.captionFaint),
        const SizedBox(height: 4),
        Text(value, style: AppText.display.copyWith(fontSize: 22)),
      ],
    );
  }
}

/// The way in and the way through to the page.
class _Actions extends StatelessWidget {
  const _Actions({
    required this.card,
    required this.isStretched,
    required this.onJoin,
    required this.onOpen,
  });

  final TournamentCard card;
  final bool isStretched;

  /// Null while an entry is on its way to the server.
  final VoidCallback? onJoin;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments;
    const padding = EdgeInsets.symmetric(horizontal: 18, vertical: 9);

    return Row(
      mainAxisSize: isStretched ? .max : .min,
      children: [
        if (card.isJoined)
          Text(
            t.row.youAreIn,
            style: AppText.captionStrong.copyWith(color: Palette.yellow),
          )
        else if (!card.hasEnded)
          _Action(
            isStretched: isStretched,
            child: GoldButton(
              onPressed: onJoin,
              padding: padding,
              child: Text(t.row.join),
            ),
          ),
        const SizedBox(width: 10),
        _Action(
          isStretched: isStretched,
          child: GhostButton(
            onPressed: onOpen,
            padding: padding,
            child: Text(t.openPage),
          ),
        ),
      ],
    );
  }
}

/// Full width on a phone, intrinsic everywhere else.
class _Action extends StatelessWidget {
  const _Action({required this._isStretched, required this._child});

  final bool _isStretched;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    return _isStretched ? Expanded(child: _child) : _child;
  }
}

class _SponsorStrip extends StatelessWidget {
  const _SponsorStrip({required this.name, required this.slug});

  final String name;

  /// Null for a sponsor named in the copy but not registered as a brand —
  /// there is no page to send anyone to.
  final String? slug;

  @override
  Widget build(BuildContext context) {
    final destination = slug;

    return Row(
      children: [
        Pill(child: Text(context.t.tournaments.row.sponsored)),
        const SizedBox(width: 10),
        Text(name.toUpperCase(), style: AppText.captionStrong),
        if (destination != null) ...[
          const Spacer(),
          TextButton(
            onPressed: () => SponsorRoute(destination).go(context),
            child: Text(
              context.t.tournaments.row.aboutSponsor,
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
        ],
      ],
    );
  }
}

class _DetailColumn extends StatelessWidget {
  const _DetailColumn({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(title.toUpperCase(), style: AppText.captionFaint),
          const SizedBox(height: 8),
          child,
        ],
      ),
    );
  }
}

class _Podium extends StatelessWidget {
  const _Podium({required this.prizes});

  final List<double> prizes;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      children: prizes.indexed
          .map(
            (entry) => Row(
              mainAxisSize: .min,
              children: [
                Text(
                  formatPlace(context, entry.$1 + 1),
                  style: AppText.captionFaint,
                ),
                const SizedBox(width: 6),
                CoinAmount(amount: formatMoney(entry.$2), size: 12),
              ],
            ),
          )
          .toList(),
    );
  }
}

class _EntryChips extends StatelessWidget {
  const _EntryChips({required this.card});

  final TournamentCard card;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.detail;
    final rating = formatRatingWindow(context, card.ratingMin, card.ratingMax);

    // An empty field before the start is an invitation, not a zero.
    final isOpenAndEmpty =
        card.playerCount == 0 && card.status == .scheduled && !card.isJoined;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _Chip(
          icon: Icons.sports_esports_rounded,
          label:
              '${formatTimeControl(card.timeBaseMs, card.timeIncrementMs)} · '
              '${card.speed.label(context)}',
        ),
        _Chip(label: card.variant.label(context)),
        _Chip(
          icon: Icons.schedule_rounded,
          label: formatDuration(Duration(minutes: card.durationMins)),
        ),
        if (isOpenAndEmpty)
          _Chip(
            icon: Icons.person_add_alt_1_rounded,
            label: t.beFirst,
            isHighlighted: true,
          )
        else
          _Chip(
            icon: Icons.person_rounded,
            label: t.players(taken: card.playerCount, cap: card.maxPlayers),
          ),
        if (rating != null)
          _Chip(icon: Icons.leaderboard_rounded, label: rating),
        if (card.minReputation > 0)
          _Chip(
            icon: Icons.shield_rounded,
            label: t.reputation(min: card.minReputation),
          ),
        if (card.recordingMode == .full)
          _Chip(icon: Icons.videocam_rounded, label: t.recRequired),
        if (card.recordingMode == .optional)
          _Chip(icon: Icons.videocam_outlined, label: t.recOptional),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, this.icon, this.isHighlighted = false});

  final String label;
  final IconData? icon;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final color = isHighlighted ? Palette.yellow : AppText.caption.color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isHighlighted ? Palette.yellowFill08 : Palette.navy3,
        borderRadius: AppRadii.brSm,
        border: Border.all(
          color: isHighlighted ? Palette.lineStrong : Palette.line,
        ),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 6),
          ],
          Text(label, style: AppText.caption.copyWith(color: color)),
        ],
      ),
    );
  }
}
