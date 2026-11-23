import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notification_tile.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/notifications_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

/// Short enough that the card's own cap — the window height less 100 — is the
/// only thing that can hold the feed in.
const _window = Size(500, 600);
final _maxCardHeight = _window.height - 100;

List<Notification> _feed(int count) {
  final midnight = DateTime.now().subtract(const Duration(days: 4));

  return List.generate(
    count,
    (index) => Notification(
      id: index + 1,
      type: .tournamentPrizeWon,
      createdAt: midnight,
      message: 'Something happened',
      read: true,
      link: '/tournament/t1',
    ),
  );
}

/// Serves the feed from memory, like `notifications_list_test.dart` — the seam
/// is the repository so the controller's own paging stays under test.
class _FakeRepository implements NotificationsRepository {
  _FakeRepository({this.page = const []});

  final List<Notification> page;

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
  Future<int> fetchUnreadCount() async => 0;

  @override
  Future<void> markAllRead() async {}

  @override
  Future<void> markRead(Notification notification) async {}
}

Future<void> _pump(WidgetTester tester, {required int count}) async {
  await tester.binding.setSurfaceSize(_window);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
        notificationsRepositoryProvider.overrideWith(
          (ref) => _FakeRepository(page: _feed(count)),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          // The bell's overlay is laid out loose against the top of the
          // window, exactly as `FlexibleDropdown` places it.
          home: Scaffold(
            body: Align(
              alignment: .topLeft,
              child: NotificationsCard(onOpenSettings: () {}),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a feed longer than the window stays inside the card', (
    tester,
  ) async {
    // The card caps itself at the window height less 100 and hands the feed a
    // `Flexible` so the scroll view takes what is left. That `Flexible` is
    // dead unless the chrome around it passes a bounded height down: a Column
    // lays a non-flexible child out with an unbounded main axis, so the list
    // sized itself to all 24 rows, the rows painted straight through the
    // card's rounded border, and the footer went off the bottom of the window
    // where nobody could reach "All notification settings".
    await _pump(tester, count: 24);

    final card = tester.getRect(find.byType(DropdownCard));
    final feed = tester.getRect(find.byType(SingleChildScrollView));

    final footer = tester.getRect(
      find.text(
        TranslationProvider.of(
          tester.element(find.byType(NotificationsCard)),
        ).translations.notifications.notificationsCard.allSettings,
      ),
    );

    expect(card.height, lessThanOrEqualTo(_maxCardHeight));
    expect(feed.bottom, lessThanOrEqualTo(card.bottom));
    expect(footer.bottom, lessThanOrEqualTo(card.bottom));

    // A row that does not fit has to be scrolled to, not painted outside the
    // card: the rows the viewport cannot show are what make the scroll view a
    // scroll view, and with the feed sized to its content there is nothing to
    // scroll and nothing stopping it.
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;

    expect(position.maxScrollExtent, greaterThan(0));
    expect(
      tester.getRect(find.bySubtype<NotificationTile>().first).top,
      greaterThanOrEqualTo(card.top),
    );
  });

  testWidgets('a feed that fits leaves the card its own height', (
    tester,
  ) async {
    // The cap is a ceiling, not a height: a dropdown holding one notification
    // must not stretch to within 100px of the bottom of the window. This is
    // what separates a `Flexible` fix from an `Expanded` one.
    await _pump(tester, count: 1);

    final card = tester.getRect(find.byType(DropdownCard));

    expect(card.height, lessThan(_maxCardHeight * 0.8));
  });
}
