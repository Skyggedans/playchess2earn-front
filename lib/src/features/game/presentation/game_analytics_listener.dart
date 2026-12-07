import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/analytics/providers/analytics.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/analytics/game_analytics.dart';

/// Tells GA4 when the player's game on this page starts and finishes
/// (EG-871). Call it from `build`, beside `listenForGameSounds`.
void listenForGameAnalytics(WidgetRef ref, String gameId) {
  ref.listen(gameStateFeedProvider(gameId), (previous, next) {
    final state = next.value;

    if (state == null) return;

    final event = gameAnalyticsEventFor(previous: previous?.value, next: state);

    if (event == null) return;

    ref.read(analyticsProvider).log(event);
  });
}
