import 'package:clock/clock.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_cta.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_priority.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notification_visuals.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_list.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');
const _sender = User(
  id: 2,
  email: 'alice@test',
  nickname: 'alice',
  rating: 1600,
);

class _RecordingRepository implements NotificationsRepository {
  _RecordingRepository({this.page = const []});

  final List<Notification> page;
  final markedRead = <int>[];

  @override
  Future<void> markRead(Notification notification) async {
    markedRead.add(notification.id);
  }

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => (page == 0 ? this.page : <Notification>[]).lock;

  @override
  Stream<IList<Notification>> watchForUser(int userId) =>
      const Stream<IList<Notification>>.empty();

  @override
  Future<void> accept(Notification notification) async {}

  @override
  Future<void> decline(Notification notification) async {}

  @override
  Future<void> delete(Notification notification) async {}

  @override
  Future<int> fetchUnreadCount() async =>
      page.where((notification) => !notification.read).length;

  @override
  Future<void> markAllRead() async {}
}

Future<void> _pump(
  WidgetTester tester,
  Notification notification, {
  _RecordingRepository? repository,
  List<String>? visited,
}) async {
  await tester.binding.setSurfaceSize(const Size(500, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final feed = repository ?? _RecordingRepository(page: [notification]);

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(
          body: SingleChildScrollView(child: NotificationsList()),
        ),
      ),
      GoRoute(
        path: '/:rest',
        builder: (context, state) {
          visited?.add(state.uri.path);

          return const Scaffold(body: Text('destination'));
        },
      ),
      // Two segments as well: the DM link is `/messages/{conversationId}`, and
      // a one-segment catch-all silently swallows it instead of navigating.
      GoRoute(
        path: '/:rest/:sub',
        builder: (context, state) {
          visited?.add(state.uri.path);

          return const Scaffold(body: Text('destination'));
        },
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
        notificationsRepositoryProvider.overrideWith((ref) => feed),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Notification _notification({
  NotificationType type = .tournamentPrizeWon,
  User? fromUser,
  String? link,
  String? message,
  bool read = false,
  NotificationPriority priority = .fyi,
  DateTime? createdAt,
  String? meta,
  DateTime? deadline,
  NotificationCta? cta,
}) => Notification(
  id: 7,
  type: type,
  createdAt: createdAt ?? DateTime(2026, 8, 20, 14, 30),
  fromUser: fromUser,
  message: message,
  link: link,
  read: read,
  priority: priority,
  meta: meta,
  deadline: deadline,
  cta: cta,
);

/// A deadline [seconds] from the test binding's clock, which is the one the
/// countdown reads — negative for one already passed.
DateTime _in(double seconds) =>
    clock.now().add(Duration(milliseconds: (seconds * 1000).round()));

/// A stamp [ago] before the real clock.
///
/// Relative rather than fixed because the tile reads the wall clock — and
/// subtracting whole days keeps the calendar distance exact whatever hour the
/// suite runs at.
DateTime _ago(Duration ago) => DateTime.now().subtract(ago);

void main() {
  testWidgets('every type carries its own badge glyph', (tester) async {
    await _pump(tester, _notification(type: .gameStakeWon));

    expect(
      find.descendant(
        of: find.byType(GlyphBadge),
        matching: find.byIcon(NotificationType.gameStakeWon.visual.icon),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a row follows its link and marks it read', (
    tester,
  ) async {
    // Seven of the fifteen types used to render with no tap handler at all —
    // a tournament alert or a Tribunal verdict was a dead end.
    final notification = _notification(link: '/g42');
    final repository = _RecordingRepository(page: [notification]);
    final visited = <String>[];

    await _pump(tester, notification, repository: repository, visited: visited);

    await tester.tap(find.byType(GlyphBadge));
    await tester.pumpAndSettle();

    expect(visited, ['/g42']);
    expect(repository.markedRead, [7]);
  });

  testWidgets('a row with no link is still readable, and marks itself read', (
    tester,
  ) async {
    // An older server sends no link at all. The row must degrade to
    // "unread → read" rather than throwing on a null route.
    final notification = _notification();
    final repository = _RecordingRepository(page: [notification]);

    await _pump(tester, notification, repository: repository);

    await tester.tap(find.byType(GlyphBadge));
    await tester.pumpAndSettle();

    expect(repository.markedRead, [7]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a sender-shaped notification with no sender does not crash', (
    tester,
  ) async {
    // `_SenderRow` used to force-unwrap `fromUser`, so one notification saved
    // without it took the whole bell down rather than just its own row.
    await _pump(tester, _notification(type: .followed));

    expect(tester.takeException(), isNull);
    expect(find.text('started following you'), findsOneWidget);
  });

  testWidgets('an invite offers accept and decline', (tester) async {
    await _pump(tester, _notification(type: .inviteToGame, fromUser: _sender));

    expect(find.text('Accept'), findsOneWidget);
    expect(find.text('Decline'), findsOneWidget);
  });

  testWidgets('an already-accepted game does not offer them', (tester) async {
    // The buttons were rendered on GAME_ACCEPTED too, offering the challenger
    // a choice about a game that had already started.
    await _pump(tester, _notification(type: .gameAccepted, fromUser: _sender));

    expect(find.text('Accept'), findsNothing);
    expect(find.text('Decline'), findsNothing);
  });

  testWidgets('a settled stake shows its amount in the direction it went', (
    tester,
  ) async {
    await _pump(
      tester,
      _notification(type: .gameStakeLost, message: r'-$10.00'),
    );

    expect(find.text('Stake settled'), findsOneWidget);
    expect(find.text(r'-$10.00'), findsOneWidget);
  });

  testWidgets('an act-now row wears its band, a quiet one does not', (
    tester,
  ) async {
    // The band is the server's ranking made visible. Labelling every row
    // "FYI" would badge the majority of the list and cost the other two bands
    // the contrast that makes them mean anything.
    await _pump(
      tester,
      _notification(type: .inviteToGame, fromUser: _sender, priority: .actNow),
    );

    expect(find.text('ACTION NEEDED'), findsOneWidget);
  });

  testWidgets('a money row is banded too', (tester) async {
    await _pump(
      tester,
      _notification(type: .gameStakeWon, message: r'+$18.00', priority: .money),
    );

    expect(find.text('MONEY'), findsOneWidget);
  });

  testWidgets('an FYI row carries no band at all', (tester) async {
    await _pump(tester, _notification(type: .followed));

    expect(find.text('FYI'), findsNothing);
    expect(find.byType(PriorityPill), findsNothing);
  });

  // The DM backend shipped a type the client enum never grew, so this row
  // rendered as "New notification" with the grey fallback glyph and no sender
  // — the whole content of a message row is who sent it and what it said.
  testWidgets('a direct message names its sender and shows the line', (
    tester,
  ) async {
    await _pump(
      tester,
      _notification(
        type: .directMessage,
        fromUser: _sender,
        message: 'good game earlier',
        link: '/messages/12',
      ),
    );

    expect(find.text('alice'), findsOneWidget);
    expect(find.text('sent you a message'), findsOneWidget);
    expect(find.text('good game earlier'), findsOneWidget);
    expect(find.text('New notification'), findsNothing);
  });

  testWidgets('a direct-message row opens the thread', (tester) async {
    final notification = _notification(
      type: .directMessage,
      fromUser: _sender,
      message: 'good game earlier',
      link: '/messages/12',
    );

    final repository = _RecordingRepository(page: [notification]);
    final visited = <String>[];

    await _pump(tester, notification, repository: repository, visited: visited);

    await tester.tap(find.byType(GlyphBadge));
    await tester.pumpAndSettle();

    expect(visited, ['/messages/12']);
  });

  /// The notification the boost panel promises in writing before it takes the
  /// money for a bid (EG-372).
  ///
  /// The row, not the route: the link is `/` — the lobby, where the Boost
  /// button that buys the place back is — and this harness's `/` is the list
  /// itself, so there is nothing for it to observe. Which link the type gets
  /// is decided and tested on the server (`NotificationLinkTest`).
  testWidgets('an outbid game names itself rather than reading as unknown', (
    tester,
  ) async {
    await _pump(tester, _notification(type: .lobbyGameOutbid, link: '/'));

    expect(find.text('Your game slipped down the lobby'), findsOneWidget);
    expect(find.text('New notification'), findsNothing);
    expect(find.byIcon(Icons.bolt), findsOneWidget);
  });

  /// The player a cheat beat is told when the verdict against that cheat is
  /// overturned — and that their refund stands. The row opens the archive,
  /// where both panels' reasoning is.
  testWidgets('an overturned verdict names itself and opens the archive', (
    tester,
  ) async {
    final notification = _notification(
      type: .fairPlayVerdictOverturned,
      link: '/@me/tribunal',
    );

    final visited = <String>[];

    await _pump(tester, notification, visited: visited);

    expect(
      find.text('Fair play — verdict overturned on appeal'),
      findsOneWidget,
    );

    await tester.tap(find.byType(GlyphBadge));
    await tester.pumpAndSettle();

    expect(visited, ['/@me/tribunal']);
  });

  /// The rail printed a time of day unconditionally, so a row three days old
  /// under the "Earlier" heading said "14:05" — an hour of a day the reader
  /// was never told.
  testWidgets('a row from minutes ago must say how many minutes', (
    tester,
  ) async {
    await _pump(
      tester,
      _notification(createdAt: _ago(const Duration(minutes: 5))),
    );

    expect(find.text('5 min'), findsOneWidget);
  });

  testWidgets('a row from a day back must say Yesterday', (tester) async {
    await _pump(
      tester,
      _notification(createdAt: _ago(const Duration(days: 1))),
    );

    expect(find.text('Yesterday'), findsOneWidget);
  });

  testWidgets('a row from three days back must say three days', (tester) async {
    await _pump(
      tester,
      _notification(createdAt: _ago(const Duration(days: 3))),
    );

    expect(find.text('3 days'), findsOneWidget);
  });

  testWidgets('past a week the row must name the date', (tester) async {
    final stamp = _ago(const Duration(days: 9));

    await _pump(tester, _notification(createdAt: stamp));

    expect(find.text(DateFormat.MMMd('en').format(stamp)), findsOneWidget);
  });

  /// The tile prints the stamp twice — once in the rail, once in the invite
  /// footer, which used to print a bare weekday. A tile with a footer and one
  /// without it must not say different things about the same moment.
  testWidgets('an invite footer must say the same thing as the rail', (
    tester,
  ) async {
    await _pump(
      tester,
      _notification(
        type: .inviteToGame,
        fromUser: _sender,
        createdAt: _ago(const Duration(days: 3)),
      ),
    );

    expect(find.text('3 days'), findsNWidgets(2));
  });

  testWidgets('a row must say which screen it opens', (tester) async {
    await _pump(tester, _notification(link: '/tournament/t1'));

    expect(find.text('opens · Tournament ↗'), findsOneWidget);
  });

  testWidgets('a player-shaped row must name the profile it opens', (
    tester,
  ) async {
    await _pump(
      tester,
      _notification(type: .followed, fromUser: _sender, link: '/@alice'),
    );

    expect(find.text('opens · Profile ↗'), findsOneWidget);
  });

  testWidgets('a row whose link names no known screen must say nothing', (
    tester,
  ) async {
    await _pump(tester, _notification());

    expect(find.textContaining('opens ·'), findsNothing);
  });

  // ---- meta line, countdown and call to action (EG-761) -----------------

  testWidgets('a row must show the meta line its server composed', (
    tester,
  ) async {
    await _pump(
      tester,
      _notification(type: .tournamentStarting, meta: r'$250 prize fund'),
    );

    expect(find.text(r'$250 prize fund'), findsOneWidget);
  });

  testWidgets('a tournament reminder must count down to its start, live', (
    tester,
  ) async {
    // 9:41.5 left reads 9:42 — the last second shows until it has gone, as on
    // the game clocks.
    await _pump(
      tester,
      _notification(
        type: .tournamentStarting,
        link: '/tournament/t9',
        deadline: _in(9 * 60 + 41.5),
      ),
    );

    expect(find.text('Starts in 9:42'), findsOneWidget);

    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Starts in 9:41'), findsOneWidget);
  });

  testWidgets('a deadline past an hour must count the hours too', (
    tester,
  ) async {
    await _pump(
      tester,
      _notification(type: .yourMove, fromUser: _sender, deadline: _in(3725)),
    );

    expect(find.text('1:02:05 left'), findsOneWidget);
  });

  testWidgets('a deadline already gone must not count at all', (tester) async {
    await _pump(
      tester,
      _notification(type: .tournamentStarting, deadline: _in(-5)),
    );

    expect(find.textContaining('Starts in'), findsNothing);
  });

  testWidgets('a your-move row must offer the move, and the button must open '
      'the board and mark the row read', (tester) async {
    final notification = _notification(
      type: .yourMove,
      fromUser: _sender,
      link: '/g42',
      cta: .makeMove,
    );

    final repository = _RecordingRepository(page: [notification]);
    final visited = <String>[];

    await _pump(tester, notification, repository: repository, visited: visited);

    await tester.tap(find.text('Make your move →'));
    await tester.pumpAndSettle();

    expect(visited, ['/g42']);
    expect(repository.markedRead, [7]);
  });

  testWidgets('a tournament reminder must offer its lobby', (tester) async {
    await _pump(
      tester,
      _notification(
        type: .tournamentStarting,
        link: '/tournament/t9',
        cta: .openTournament,
      ),
    );

    expect(find.text('Go to lobby →'), findsOneWidget);
  });

  testWidgets('an arena board that is ready must offer to play it', (
    tester,
  ) async {
    await _pump(
      tester,
      _notification(type: .tournamentGameReady, link: '/g7', cta: .playGame),
    );

    expect(find.text('Play →'), findsOneWidget);
  });

  testWidgets('a row from an older server, with none of the three, must draw '
      'none of them and still render', (tester) async {
    await _pump(
      tester,
      _notification(type: .tournamentStarting, link: '/tournament/t9'),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Tournament starting'), findsOneWidget);
    expect(find.textContaining('Starts in'), findsNothing);
    expect(find.textContaining('→'), findsNothing);
  });

  testWidgets('a button with nowhere to go must not be drawn', (tester) async {
    await _pump(tester, _notification(type: .yourMove, cta: .makeMove));

    expect(find.text('Make your move →'), findsNothing);
  });

  // The fair-play review of a paid puzzle payout ends one of two ways
  // (EG-824); neither may read as "New notification".
  testWidgets('a credited puzzle payout names itself and opens the wallet', (
    tester,
  ) async {
    final visited = <String>[];

    await _pump(
      tester,
      _notification(type: .puzzlePayoutCredited, link: '/@me/wallet'),
      visited: visited,
    );

    expect(find.text('Puzzle winnings credited'), findsOneWidget);
    expect(find.text('New notification'), findsNothing);
    expect(find.byIcon(Icons.savings_outlined), findsOneWidget);

    await tester.tap(find.byType(GlyphBadge));
    await tester.pumpAndSettle();

    expect(visited, ['/@me/wallet']);
  });

  testWidgets('a refused puzzle payout names itself and opens the Tribunal', (
    tester,
  ) async {
    final visited = <String>[];

    await _pump(
      tester,
      _notification(type: .puzzlePayoutRefused, link: '/@me/tribunal'),
      visited: visited,
    );

    expect(
      find.text('Puzzle payout refused after fair-play review'),
      findsOneWidget,
    );
    expect(find.text('New notification'), findsNothing);
    expect(find.byIcon(Icons.gavel_rounded), findsOneWidget);

    await tester.tap(find.byType(GlyphBadge));
    await tester.pumpAndSettle();

    expect(visited, ['/@me/tribunal']);
  });
}
