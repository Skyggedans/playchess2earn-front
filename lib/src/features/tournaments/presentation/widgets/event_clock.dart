import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

/// How long until a schedule row's event starts, or until it ends once it is
/// running.
///
/// A schedule row is fetched once and gets no frames, so the server's stamp is
/// carried forward by a local second hand — the same arrangement as the
/// tournament page's own clock.
class EventClock extends HookWidget {
  const EventClock({super.key, required this._card});

  final TournamentCard _card;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.hero;
    final seconds = useState(0);

    useInterval(() => seconds.value++, const Duration(seconds: 1));

    useEffect(() {
      seconds.value = 0;

      return null;
    }, [_card.serverNow]);

    final now = _card.serverNow.add(Duration(seconds: seconds.value));

    final (label, value) = _card.isRunningNow
        ? (t.endsIn, formatCountdown(_card.endsAt.difference(now)))
        : (t.startsIn, formatLead(context, _card.startsAt.difference(now)));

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
