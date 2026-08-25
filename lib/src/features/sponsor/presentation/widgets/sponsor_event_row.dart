import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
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
    final winner = event.winnerNickname;
    final isPhone = MediaQuery.sizeOf(context).width <= Breakpoints.phone;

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
                  Text(
                    event.name,
                    style: AppText.bodyStrong,
                    maxLines: 1,
                    overflow: .ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    '${formatTimeControl(event.timeBaseMs, event.timeIncrementMs)} · '
                    '${event.speed.name}',
                    style: AppText.captionFaint,
                  ),
                ],
              ),
            ),
            if (!isPhone) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  winner != null
                      ? t.wonBy(nickname: winner)
                      : formatEventDate(event.startsAt, DateTime.now()),
                  style: AppText.caption.copyWith(
                    color: tone == .live ? Palette.red : Palette.inkDim,
                  ),
                  textAlign: .right,
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
              ),
              const SizedBox(width: 16),
              Text(
                t.players(count: event.players),
                style: AppText.captionFaint,
              ),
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
