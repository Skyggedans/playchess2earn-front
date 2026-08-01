import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The session clock.
///
/// Counts down from the server's own [deadlineAt] measured against the
/// [serverNow] it was sent with, not from a duration this device started. A
/// device with a wrong clock — or one the player set forward — therefore shows
/// the wrong time and nothing more; the server rejects a late move regardless.
class PuzzleClock extends HookWidget {
  const PuzzleClock({
    super.key,
    required this._deadlineAt,
    required this._serverNow,
  });

  final DateTime? _deadlineAt;
  final DateTime _serverNow;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.solve;
    final deadline = _deadlineAt;

    // How far this device's clock is from the server's, measured once. Every
    // tick is then read through that offset.
    final skew = useMemoized(() => DateTime.now().difference(_serverNow), [
      _serverNow,
    ]);

    final remaining = useState(_remainingFrom(deadline, skew));

    useEffect(() {
      if (deadline == null) return null;

      final timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
        remaining.value = _remainingFrom(deadline, skew);
      });

      return timer.cancel;
    }, [deadline, skew]);

    if (deadline == null) {
      return const SizedBox.shrink();
    }

    final left = remaining.value;
    final isUrgent = left.inSeconds <= 15;

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(
          _format(left),
          style: AppText.display.copyWith(
            fontSize: 30,
            color: isUrgent ? Palette.red : Palette.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(t.timeLeft, style: AppText.caption),
      ],
    );
  }

  static Duration _remainingFrom(DateTime? deadline, Duration skew) {
    if (deadline == null) return Duration.zero;

    final left = deadline.difference(DateTime.now().subtract(skew));

    return left.isNegative ? Duration.zero : left;
  }

  /// Rounds up, the way a countdown should: a session with 94.99s left has not
  /// spent that second yet, and truncating would show 1:34 the instant a 1:35
  /// clock started.
  static String _format(Duration value) {
    final total = (value.inMilliseconds / 1000).ceil();
    final minutes = total ~/ 60;
    final seconds = total % 60;

    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
