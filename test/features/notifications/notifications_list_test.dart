import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/unread_dot.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_list.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

Notification _notification({
  required int id,
  required DateTime createdAt,
  bool read = false,
  String? message = 'Something happened',
}) => Notification(
  id: id,
  type: .tournamentPrizeWon,
  createdAt: createdAt,
  message: message,
  read: read,
  link: '/tournament/t1',
);

/// Serves the feed from memory. The seam is the repository rather than the
/// controller so the controller's own paging, sorting and dedup logic stays
/// under test instead of being stubbed out.
class _FakeRepository implements NotificationsRepository {
  _FakeRepository({this.page = const [], this.pageError, this.streamError});

  final List<Notification> page;
  final Object? pageError;
  final Object? streamError;

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async {
    if (pageError != null) throw pageError!;

    return (page == 0 ? this.page : <Notification>[]).lock;
  }

  @override
  Stream<IList<Notification>> watchForUser(int userId) => streamError != null
      ? Stream<IList<Notification>>.error(streamError!)
      : const Stream<IList<Notification>>.empty();

  @override
  Future<void> accept(Notification notification) async {}

  @override
  Future<void> clearAll() async {}

  @override
  Future<void> decline(Notification notification) async {}

  @override
  Future<void> delete(Notification notification) async {}

  @override
  Future<int> fetchUnreadCount() async =>
      page.where((notification) => !notification.read).length;

  @override
  Future<void> markAllRead() async {}

  @override
  Future<void> markRead(Notification notification) async {}
}

Future<void> _pump(
  WidgetTester tester, {
  List<Notification> notifications = const [],
  Object? pageError,
  Object? streamError,
}) async {
  await tester.binding.setSurfaceSize(const Size(500, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
        notificationsRepositoryProvider.overrideWith(
          (ref) => _FakeRepository(
            page: notifications,
            pageError: pageError,
            streamError: streamError,
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: NotificationsList()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('today and earlier are separate, labelled groups', (
    tester,
  ) async {
    final now = DateTime.now();

    await _pump(
      tester,
      notifications: [
        _notification(id: 1, createdAt: now, message: 'From today'),
        _notification(
          id: 2,
          createdAt: now.subtract(const Duration(days: 3)),
          message: 'From before',
        ),
      ],
    );

    expect(find.text('TODAY'), findsOneWidget);
    expect(find.text('EARLIER'), findsOneWidget);
    expect(find.text('From today'), findsOneWidget);
    expect(find.text('From before'), findsOneWidget);
  });

  testWidgets('a group with nothing in it is not rendered at all', (
    tester,
  ) async {
    await _pump(
      tester,
      notifications: [
        _notification(
          id: 1,
          createdAt: DateTime.now().subtract(const Duration(days: 2)),
        ),
      ],
    );

    expect(find.text('TODAY'), findsNothing);
    expect(find.text('EARLIER'), findsOneWidget);
  });

  testWidgets('late last night is Earlier, not Today', (tester) async {
    // "Today" is the reader's calendar day, not a rolling 24 hours. At 01:00
    // a notification from 23:00 yesterday is eight hours old and still belongs
    // under Earlier, because that is what the word means to the person
    // reading it.
    final now = DateTime.now();
    final lastNight = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(hours: 1));

    await _pump(
      tester,
      notifications: [_notification(id: 1, createdAt: lastNight)],
    );

    expect(find.text('EARLIER'), findsOneWidget);
    expect(find.text('TODAY'), findsNothing);
  });

  testWidgets('only the unread rows carry a dot', (tester) async {
    final now = DateTime.now();

    await _pump(
      tester,
      notifications: [
        _notification(id: 1, createdAt: now),
        _notification(id: 2, createdAt: now, read: true),
        _notification(id: 3, createdAt: now, read: true),
      ],
    );

    expect(find.byType(UnreadDot), findsOneWidget);
  });

  testWidgets('an empty inbox says so, and offers a way out of it', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text("You're all caught up"), findsOneWidget);
    expect(find.text('Find a game'), findsOneWidget);
  });

  testWidgets('a broken feed says so instead of claiming the inbox is empty', (
    tester,
  ) async {
    // The empty and error states used to share an `orElse` arm, so a failed
    // stream rendered as "You're all caught up" — the app confidently telling
    // the user nothing is waiting when it has no idea either way.
    await _pump(tester, streamError: Exception('boom'));

    expect(find.text("Couldn't load your notifications"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text("You're all caught up"), findsNothing);
  });

  testWidgets('a failed history page leaves the live feed working', (
    tester,
  ) async {
    // History is an enrichment of the live stream, not a precondition for it.
    // Letting a failed page turn the provider into an AsyncError would replace
    // a working bell with an error card — strictly worse than the bell we had
    // before history existed.
    await _pump(tester, pageError: Exception('boom'));

    expect(find.text("Couldn't load your notifications"), findsNothing);
    expect(find.text("You're all caught up"), findsOneWidget);
  });
}
