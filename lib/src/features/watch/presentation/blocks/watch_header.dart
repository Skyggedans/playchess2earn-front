import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

/// The Watch hub masthead: the "Watch live" headline, the lede, and how much
/// is going on — boards live platform-wide and, when the pulse frame has
/// arrived, how many people are watching them.
class WatchHeader extends StatelessWidget {
  const WatchHeader({super.key, required this._liveCount, this._watching});

  final int _liveCount;

  /// Null until the pulse arrives: no watcher count is honest then, and a zero
  /// would read as an empty hub.
  final int? _watching;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch;
    final isStacked = MediaQuery.sizeOf(context).width <= 720;

    final heading = Text.rich(
      TextSpan(
        children: [
          TextSpan(text: '${t.titleLead} '),
          TextSpan(
            text: t.titleAccent,
            style: const TextStyle(color: Palette.yellow),
          ),
        ],
      ),
      style: AppText.display.copyWith(fontSize: isStacked ? 34 : 44),
    );

    final subtitle = Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(
        t.subtitle,
        style: AppText.bodyDim.copyWith(fontSize: 15, height: 1.6),
      ),
    );

    final count = Padding(
      padding: EdgeInsets.only(top: isStacked ? 14 : 0),
      child: Row(
        mainAxisSize: .min,
        children: [
          const _LiveDot(),
          const SizedBox(width: 10),
          Text(t.liveCount(count: _liveCount), style: AppText.captionStrong),
          if (_watching case final watching?) ...[
            const SizedBox(width: 6),
            Text(
              '· ${t.watching(count: formatCompactCount(watching))}',
              style: AppText.captionStrong.copyWith(color: Palette.inkFaint),
            ),
          ],
        ],
      ),
    );

    if (isStacked) {
      return Column(
        crossAxisAlignment: .start,
        children: [heading, subtitle, count],
      );
    }

    return Row(
      crossAxisAlignment: .start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            children: [heading, subtitle],
          ),
        ),
        const SizedBox(width: 24),
        count,
      ],
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Palette.green,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x2E38CC5D), blurRadius: 0, spreadRadius: 4),
        ],
      ),
    );
  }
}
