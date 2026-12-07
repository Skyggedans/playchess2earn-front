import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/analytics/analytics.dart';

import '../../support/recording_analytics.dart';

class _BrokenSink implements AnalyticsSink {
  @override
  void send(AnalyticsEvent event) => throw StateError('tag blocked');
}

/// The product events GA4 is told about (EG-871): before them the site sent
/// page views only, and every key event read zero.
void main() {
  test('the events carry GA4 names and flat, non-personal parameters', () {
    expect(AnalyticsEvent.signUp(method: 'google').name, 'sign_up');
    expect(AnalyticsEvent.signUp(method: 'google').params, {
      'method': 'google',
    });

    expect(
      AnalyticsEvent.gameFinish(
        result: 'won',
        gameType: 'public',
        variant: 'classic',
        timeControl: '3+2',
        isStaked: true,
      ).params,
      {
        'result': 'won',
        'game_type': 'public',
        'variant': 'classic',
        'time_control': '3+2',
        'staked': 'yes',
      },
    );

    expect(AnalyticsEvent.deposit(valueUsd: 25).params, {
      'value': 25.0,
      'currency': 'USD',
    });
    expect(AnalyticsEvent.puzzleSolved().params, isEmpty);
    expect(AnalyticsEvent.puzzleSolved(theme: 'fork').params, {
      'theme': 'fork',
    });
    expect(AnalyticsEvent.tournamentJoin.name, 'tournament_join');
    expect(AnalyticsEvent.rematch(action: 'offer').params, {'action': 'offer'});
  });

  test('an event reaches the sink', () {
    final sink = RecordingAnalyticsSink();

    Analytics(sink).log(AnalyticsEvent.tournamentJoin);

    expect(sink.names, ['tournament_join']);
  });

  test('a sink that throws never fails the action it describes', () {
    expect(
      () => Analytics(_BrokenSink()).log(AnalyticsEvent.tournamentJoin),
      returnsNormally,
    );
  });
}
