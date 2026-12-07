/// The product events GA4 is told about (EG-871): the steps of the funnel a
/// visitor walks — signs up, starts a game, finishes it, solves a puzzle, joins
/// a tournament, asks for a rematch, deposits.
///
/// Before these, the site sent automatic page views only, so every key event
/// read zero and nobody could tell where a visitor left. The names follow
/// GA4's recommended ones where one exists (`sign_up`), so its reports read
/// them without a custom definition.
///
/// Nothing personal goes in a parameter: no nickname, no e-mail, no id.
library;

/// One event, as GA4 receives it: a name and flat parameters.
final class AnalyticsEvent {
  const AnalyticsEvent(this.name, [this.params = const {}]);

  /// An account was created. [method] is `email`, `google` or `wallet`.
  factory AnalyticsEvent.signUp({required String method}) =>
      AnalyticsEvent('sign_up', {'method': method});

  /// A player sat down to a game that has just begun — a new board or the
  /// next round of a rematch — not a page opened on one already under way.
  factory AnalyticsEvent.gameStart({
    required String gameType,
    required String variant,
    required String timeControl,
    required bool isStaked,
  }) => AnalyticsEvent('game_start', {
    'game_type': gameType,
    'variant': variant,
    'time_control': timeControl,
    'staked': isStaked ? 'yes' : 'no',
  });

  /// A player's game ended. [result] is `won`, `lost`, `drawn` or `aborted`.
  factory AnalyticsEvent.gameFinish({
    required String result,
    required String gameType,
    required String variant,
    required String timeControl,
    required bool isStaked,
  }) => AnalyticsEvent('game_finish', {
    'result': result,
    'game_type': gameType,
    'variant': variant,
    'time_control': timeControl,
    'staked': isStaked ? 'yes' : 'no',
  });

  /// A rematch was asked for or taken up. [action] is `offer` or `accept`.
  factory AnalyticsEvent.rematch({required String action}) =>
      AnalyticsEvent('rematch', {'action': action});

  /// A puzzle was solved to its last move.
  factory AnalyticsEvent.puzzleSolved({String? theme}) =>
      AnalyticsEvent('puzzle_solved', {'theme': ?theme});

  /// A player registered for a tournament.
  static const tournamentJoin = AnalyticsEvent('tournament_join');

  /// The Kickstarter landing was opened (EG-876); [refTag] is the visitor's
  /// first-touch creator tag, a public label that names no person.
  factory AnalyticsEvent.kickstarterView({String? refTag}) =>
      AnalyticsEvent('kickstarter_view', {'ref_tag': ?refTag});

  /// A launch alert was asked for.
  static const kickstarterNotifySubmit = AnalyticsEvent('notify_submit');

  /// A link to Kickstarter was followed. [placement] is where on the page.
  factory AnalyticsEvent.kickstarterClick({required String placement}) =>
      AnalyticsEvent('kickstarter_click', {'placement': placement});

  /// A personal share link was taken.
  static const kickstarterShare = AnalyticsEvent('share');

  /// A vote was cast in the landing's poll.
  static const kickstarterVote = AnalyticsEvent('vote');

  /// Money reached the balance: [valueUsd] is what was credited. `value` and
  /// `currency` are the pair GA4 sums as a monetary figure.
  factory AnalyticsEvent.deposit({required double valueUsd}) =>
      AnalyticsEvent('deposit', {'value': valueUsd, 'currency': 'USD'});

  final String name;
  final Map<String, Object> params;

  @override
  String toString() => 'AnalyticsEvent($name, $params)';
}

/// Where events go: the page's Google tag on the web, nowhere elsewhere.
abstract interface class AnalyticsSink {
  void send(AnalyticsEvent event);
}

/// The one door the app sends events through.
///
/// Never throws: an event that cannot be sent — a blocked tag, an app binary,
/// a test — is simply not sent, and the action it describes goes ahead.
class Analytics {
  const Analytics(this._sink);

  final AnalyticsSink _sink;

  void log(AnalyticsEvent event) {
    try {
      _sink.send(event);
    } on Object {
      // Measurement must never be the reason a game or a payment fails.
    }
  }
}
