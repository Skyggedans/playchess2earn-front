import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// Which group a row belongs to, which is the only thing that changes about it.
enum SponsorEventTone {
  live,
  upcoming,
  past;

  Color get dot => switch (this) {
    .live => Palette.red,
    .upcoming => Palette.yellow,
    .past => Palette.inkFaint,
  };
}

/// One of the brand's events.
class SponsorEventRow extends StatelessWidget {
  const SponsorEventRow({
    super.key,
    required this.event,
    required this.tone,
    required this.onTap,
  });

  final SponsorEvent event;
  final SponsorEventTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.events;
    final isPhone = MediaQuery.sizeOf(context).width <= Breakpoints.phone;
    final status = _Status(event: event, tone: tone);
    final players = Text(
      t.players(count: formatSponsorCount(event.players)),
      style: AppText.captionFaint,
    );

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Row(
          children: [
            _Dot(tone: tone),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          event.name,
                          style: AppText.bodyStrong,
                          maxLines: 1,
                          overflow: .ellipsis,
                        ),
                      ),
                      if (event.eventClass != .unknown) ...[
                        const SizedBox(width: 8),
                        EventClassChip(
                          event.eventClass,
                          key: E2eKeys.eventClassChip(event.id),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 1),
                  Text(
                    '${formatTimeControl(event.timeBaseMs, event.timeIncrementMs)} · '
                    '${event.speed.name}',
                    style: AppText.captionFaint,
                  ),
                  // No room beside the name on a phone, so what sits there on
                  // a wider screen moves under it rather than disappearing.
                  if (isPhone) ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 10,
                      runSpacing: 2,
                      crossAxisAlignment: .center,
                      children: [status, players],
                    ),
                  ],
                ],
              ),
            ),
            if (!isPhone) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Align(alignment: .centerRight, child: status),
              ),
              const SizedBox(width: 16),
              players,
            ],
            const SizedBox(width: 16),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 86),
              child: Align(
                alignment: .centerRight,
                child: CoinAmount(
                  amount: formatSponsorMoney(event.pool),
                  style: AppText.bodyBold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Who won it, how long it has left, or when it starts — whichever the row
/// has to say.
class _Status extends StatelessWidget {
  const _Status({required this.event, required this.tone});

  final SponsorEvent event;
  final SponsorEventTone tone;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.events;
    final winner = event.winnerNickname;
    final endsAt = event.endsAt;
    final style = AppText.caption.copyWith(
      color: tone == .live ? Palette.red : Palette.inkDim,
    );

    if (winner != null) {
      return Row(
        mainAxisSize: .min,
        children: [
          UserAvatar(
            avatarUrl: event.winnerAvatarUrl,
            nickname: winner,
            size: 22,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              t.wonBy(nickname: winner),
              style: style,
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
        ],
      );
    }

    final now = DateTime.now();

    // An arena has no rounds to count, so a live row says how long it has
    // left. Past its end it is settling, and must not claim time it lacks.
    final label = tone == .live && endsAt != null
        ? switch (formatTimeLeft(endsAt, now)) {
            final left? => t.endsIn(time: left),
            null => t.endingNow,
          }
        : formatEventDate(event.startsAt, now);

    return Text(
      label,
      style: style,
      textAlign: .right,
      maxLines: 1,
      overflow: .ellipsis,
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.tone});

  final SponsorEventTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 9,
      height: 9,
      decoration: BoxDecoration(
        color: tone.dot,
        shape: .circle,
        // The glow marks the one row that is happening right now, which is the
        // only thing on the page that changes while you look at it.
        boxShadow: tone == .live
            ? [
                BoxShadow(
                  color: Palette.red.withValues(alpha: 0.25),
                  blurRadius: 0,
                  spreadRadius: 4,
                ),
              ]
            : null,
      ),
    );
  }
}
