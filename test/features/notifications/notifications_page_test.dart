import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/unread_dot.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/notifications/presentation/pages/notifications_page.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

Notification _notification(int id, {bool read = false}) => Notification(
  id: id,
  type: .tournamentPrizeWon,
  createdAt: DateTime.now().subtract(Duration(minutes: id)),
  message: 'Notification $id',
  read: read,
);

class _PagedRepository implements NotificationsRepository {
  _PagedRepository({required this.pages});

  final List<List<Notification>> pages;
  var markAllReadCalls = 0;

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => (page < pages.length ? pages[page] : <Notification>[]).lock;

  /// What the server would answer, not what the fixture says: once mark-all-read
  /// has landed there is nothing unread left, and a fake that kept counting the
  /// fixture would make the badge look broken when it is not.
  @override
  Future<int> fetchUnreadCount() async => markAllReadCalls > 0
      ? 0
      : pages
            .expand((page) => page)
            .where((notification) => !notification.read)
            .length;

  @override
  Future<void> markAllRead() async {
    markAllReadCalls += 1;
  }

  @override
  Stream<IList<Notification>> watchForUser(int userId) =>
      const Stream<IList<Notification>>.empty();

  @override
  Future<void> accept(Notification notification) async {}

  @override
  Future<void> clearAll() async {}

  @override
  Future<void> decline(Notification notification) async {}

  @override
  Future<void> delete(Notification notification) async {}

  @override
  Future<void> markRead(Notification notification) async {}
}

Future<void> _pump(
  WidgetTester tester,
  _PagedRepository repository, {
  Size surface = const Size(390, 2400),
}) async {
  tester.view.physicalSize = surface;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
        notificationsRepositoryProvider.overrideWith((ref) => repository),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const NotificationsPage(),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the page shows the same header and feed as the dropdown', (
    tester,
  ) async {
    await _pump(
      tester,
      _PagedRepository(
        pages: [
          [_notification(1), _notification(2)],
        ],
      ),
    );

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('2 new'), findsOneWidget);
    expect(find.text('Notification 1'), findsOneWidget);
    expect(find.text('Notification 2'), findsOneWidget);
  });

  testWidgets('mark all read clears every dot and the counter', (tester) async {
    final repository = _PagedRepository(
      pages: [
        [_notification(1), _notification(2)],
      ],
    );

    await _pump(tester, repository);

    expect(find.byType(UnreadDot), findsNWidgets(2));

    // Icon-only on a phone: the labelled button does not fit beside the title,
    // the count pill and the gear.
    await tester.tap(find.byTooltip('Mark all read'));
    await tester.pumpAndSettle();

    expect(repository.markAllReadCalls, 1);
    expect(find.byType(UnreadDot), findsNothing);
    expect(find.text('2 new'), findsNothing);
    expect(find.byTooltip('Mark all read'), findsNothing);
  });

  testWidgets('a short first page offers no way to load older ones', (
    tester,
  ) async {
    // "Load older" on a three-item inbox is a button that fetches nothing and
    // then stays there.
    await _pump(
      tester,
      _PagedRepository(
        pages: [
          [_notification(1)],
        ],
      ),
    );

    expect(find.text('Load older'), findsNothing);
  });

  testWidgets('a full first page loads the next one on demand', (tester) async {
    final first = List.generate(
      notificationsPageSize,
      (index) => _notification(index + 1),
    );

    await _pump(
      tester,
      _PagedRepository(
        pages: [
          first,
          [_notification(999, read: true)],
        ],
      ),
    );

    expect(find.text('Notification 999'), findsNothing);

    await tester.scrollUntilVisible(find.text('Load older'), 200);
    await tester.tap(find.text('Load older'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Notification 999'), 200);

    expect(find.text('Notification 999'), findsOneWidget);
  });

  testWidgets('the title is not squeezed while free space sits beside it', (
    tester,
  ) async {
    // The header put a Flexible title next to a Spacer, so the two flexing
    // children split the row between them and the Spacer won: "Notifications"
    // ellipsised to "Notifica…" with empty space right next to it. `find.text`
    // cannot see that — the widget still holds the whole string — so this
    // compares the laid-out width against what the text actually wants.
    //
    // Asserted at a comfortable width rather than a phone one: the defect is
    // structural, and at 390px the test font's 16px-per-glyph metrics make the
    // title genuinely too wide to fit, which says nothing either way.
    await _pump(
      tester,
      _PagedRepository(
        pages: [
          [_notification(1), _notification(2)],
        ],
      ),
      surface: const Size(900, 1400),
    );

    final title = tester.renderObject<RenderParagraph>(
      find.text('Notifications'),
    );

    expect(
      title.size.width,
      greaterThanOrEqualTo(title.getMaxIntrinsicWidth(double.infinity)),
    );
  });
}
