import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/integration/controllers.dart';
import 'package:playchess2earn/src/features/tournaments/integration/providers.dart';
import 'package:playchess2earn/src/features/watch/application/tournaments_adapter.dart';

/// The quiet-hours panel: what is on next, when there is barely anything live
/// to watch.
///
/// It replaces the featured board rather than the grid — whatever boards are
/// live still render below, because two of them are still two real games.
class QuietPanel extends ConsumerWidget {
  const QuietPanel({
    super.key,
    required this._liveCount,
    this._accent = Palette.yellow,
  });

  final int _liveCount;
  final Color _accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.watch.quiet;
    final next = ref.watch(nextTournamentsProvider);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 26),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          _Masthead(liveCount: _liveCount, accent: _accent),
          const SizedBox(height: 18),
          switch (next) {
            AsyncData(value: final rows) when rows.isEmpty => EmptyState.line(
              t.nothingScheduled,
              padding: EdgeInsets.zero,
            ),
            AsyncData(value: final rows) => Column(
              crossAxisAlignment: .stretch,
              mainAxisSize: .min,
              children: [
                for (final row in rows)
                  _ScheduleRow(tournament: row, accent: _accent),
              ],
            ),
            AsyncError() => Text(t.unavailable, style: AppText.captionFaint),
            _ => const _ScheduleSkeleton(),
          },
        ],
      ),
    );
  }
}

/// `wq-top` — the clock glyph and the explanation of why the page is quiet.
class _Masthead extends StatelessWidget {
  const _Masthead({required this._liveCount, required this._accent});

  final int _liveCount;
  final Color _accent;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.quiet;

    return Row(
      crossAxisAlignment: .start,
      children: [
        GlyphBadge(
          icon: Icons.schedule,
          boxSize: 52,
          iconSize: 26,
          foreground: _accent,
          radius: AppRadii.brMd,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              // "Only 0 boards live" is no way to say none (EG-826).
              Text(
                _liveCount == 0 ? t.titleNone : t.title(count: _liveCount),
                style: AppText.h3,
              ),
              const SizedBox(height: 8),
              Text(t.body, style: AppText.bodyDim.copyWith(height: 1.6)),
            ],
          ),
        ),
      ],
    );
  }
}

/// `wq-row` — one scheduled tournament: when, what, for how much, and a way to
/// be told when it starts.
class _ScheduleRow extends ConsumerWidget {
  const _ScheduleRow({required this._tournament, required this._accent});

  final TournamentCard _tournament;
  final Color _accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.watch.quiet;
    final startsAt = _tournament.startsAt.toUtc();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.isNarrowerThan(Breakpoints.phone);
        // A prize of nothing is not a prize: "0" beside a free arena read as
        // a broken number (EG-826).
        final prize = _tournament.prizePool.round();

        // The name takes the row, on up to two lines: squeezed between the
        // clock and the button on a phone it was cut to "Ho…" (EG-826).
        final details = GestureDetector(
          onTap: () => context.go('/tournament/${_tournament.id}'),
          behavior: .opaque,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  _tournament.name,
                  maxLines: 2,
                  overflow: .ellipsis,
                  style: AppText.bodyBold,
                ),
                const SizedBox(height: 3),
                _Format(tournament: _tournament, buyInLabel: t.buyIn),
              ],
            ),
          ),
        );

        final remind = _RemindButton(tournament: _tournament, accent: _accent);

        return DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Palette.line)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            // On a phone the clock and the button share the top line and the
            // name has the whole width under them.
            child: isCompact
                ? Column(
                    crossAxisAlignment: .stretch,
                    mainAxisSize: .min,
                    children: [
                      Row(
                        children: [
                          _StartTime(at: startsAt, accent: _accent),
                          const Spacer(),
                          remind,
                        ],
                      ),
                      const SizedBox(height: 8),
                      details,
                    ],
                  )
                : Row(
                    children: [
                      _StartTime(at: startsAt, accent: _accent),
                      const SizedBox(width: 16),
                      Expanded(child: details),
                      if (prize > 0) ...[
                        const SizedBox(width: 14),
                        CoinAmount(
                          amount: '$prize',
                          size: 12,
                          style: AppText.captionStrong.copyWith(color: _accent),
                        ),
                      ],
                      const SizedBox(width: 14),
                      const Icon(
                        Icons.person_outline,
                        size: 12,
                        color: Palette.inkFaint,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${_tournament.playerCount}',
                        style: AppText.captionFaint,
                      ),
                      const SizedBox(width: 14),
                      remind,
                    ],
                  ),
          ),
        );
      },
    );
  }
}

/// `wq-time` — the start in UTC, because the schedule is quoted in UTC and a
/// device clock two zones away would make the copy above it wrong.
class _StartTime extends StatelessWidget {
  const _StartTime({required this._at, required this._accent});

  final DateTime _at;
  final Color _accent;

  @override
  Widget build(BuildContext context) {
    final hh = _at.hour.toString().padLeft(2, '0');
    final mm = _at.minute.toString().padLeft(2, '0');

    // No fixed width: the display face is wide and "06:00 UTC" does not fit a
    // column sized from the mockup's pixels, so the row sizes to its content
    // and the name beside it takes the slack.
    return Row(
      crossAxisAlignment: .end,
      mainAxisSize: .min,
      children: [
        Text(
          '$hh:$mm',
          style: AppText.display.copyWith(fontSize: 22, color: _accent),
        ),
        const SizedBox(width: 4),
        Padding(
          padding: const EdgeInsets.only(bottom: 3),
          child: Text(
            context.t.watch.quiet.utc,
            style: AppText.label.copyWith(color: Palette.inkFaint),
          ),
        ),
      ],
    );
  }
}

/// `wq-mode` (`design/watch-rail.jsx:71`): "Blitz 3+2 · open · buy-in 5" —
/// the speed and clock, who may enter, then the buy-in.
class _Format extends StatelessWidget {
  const _Format({required this._tournament, required this._buyInLabel});

  final TournamentCard _tournament;
  final String _buyInLabel;

  @override
  Widget build(BuildContext context) {
    final minutes = (_tournament.timeBaseMs / 60000).round();
    final increment = (_tournament.timeIncrementMs / 1000).round();
    final speed = _tournament.speed.label(context);
    final entry = _entry(context);

    return Row(
      mainAxisSize: .min,
      children: [
        Flexible(
          child: Text(
            '$speed $minutes+$increment · $entry · $_buyInLabel ',
            overflow: TextOverflow.ellipsis,
            style: AppText.captionFaint,
          ),
        ),
        Coin(size: 10),
        const SizedBox(width: 4),
        Text('${_tournament.entryFee.round()}', style: AppText.captionFaint),
      ],
    );
  }

  /// Who may enter: "open" unless the event is held to a rating band.
  String _entry(BuildContext context) {
    final t = context.t.watch.quiet;

    return switch ((_tournament.ratingMin, _tournament.ratingMax)) {
      (final min?, final max?) => t.entryBand(min: min, max: max),
      (final min?, null) => t.entryFrom(min: min),
      (null, final max?) => t.entryUpTo(max: max),
      (null, null) => t.entryOpen,
    };
  }
}

/// The toggle. A guest is invited to sign in rather than silently ignored.
class _RemindButton extends ConsumerWidget {
  const _RemindButton({required this._tournament, required this._accent});

  final TournamentCard _tournament;
  final Color _accent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.watch.quiet;
    final controller = ref.watch(tournamentReminderControllerProvider.notifier);

    ref.watch(tournamentReminderControllerProvider);

    final isSignedIn = ref.watch(currentUserProvider).value != null;

    final isReminded = controller.isReminded(
      _tournament.id,
      fromServer: _tournament.isReminded,
    );

    return GhostButton(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      onPressed: () async {
        if (!isSignedIn) {
          _say(context, t.remindSignIn);

          return;
        }

        try {
          await controller.toggle(_tournament.id, isReminded: isReminded);

          if (context.mounted && !isReminded) {
            _say(context, t.reminderSet(name: _tournament.name));
          }
        } catch (_) {
          if (context.mounted) _say(context, t.reminderFailed);
        }
      },
      child: Row(
        mainAxisSize: .min,
        children: [
          if (isReminded) ...[
            Icon(Icons.check, size: 12, color: _accent),
            const SizedBox(width: 6),
          ],
          Text(isReminded ? t.reminded : t.remind),
        ],
      ),
    );
  }

  void _say(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _ScheduleSkeleton extends StatelessWidget {
  const _ScheduleSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        for (final _ in Iterable<int>.generate(3))
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Container(
              height: 14,
              decoration: BoxDecoration(
                color: Palette.navy3,
                borderRadius: AppRadii.brSm,
              ),
            ),
          ),
      ],
    );
  }
}
