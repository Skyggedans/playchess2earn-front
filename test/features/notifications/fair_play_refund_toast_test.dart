import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';
import 'package:playchess2earn/src/features/notifications/presentation/widgets/fair_play_refund_toast.dart';

Notification _refund({bool read = false}) => Notification(
  id: 1,
  type: NotificationType.fairPlayRefundPaid,
  createdAt: DateTime(2026, 6, 16, 9, 12),
  message:
      r'A Tribunal confirmed cheating in one of your games — $10.50 is '
      'back on your balance and 8 rating points credited back.',
  read: read,
  link: '/g-4087',
);

Notification _other() => Notification(
  id: 2,
  type: NotificationType.followed,
  createdAt: DateTime(2026, 6, 16, 9, 12),
);

Future<void> _pump(WidgetTester tester, List<Notification> feed) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        notificationsControllerProvider.overrideWith(
          () => _StubNotifications(feed),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: FairPlayRefundToast()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

class _StubNotifications extends NotificationsController {
  _StubNotifications(this._feed);

  final List<Notification> _feed;

  @override
  Stream<IList<Notification>> build() => Stream.value(_feed.lock);
}

void main() {
  testWidgets('an unread refund announces itself', (tester) async {
    await _pump(tester, [_refund()]);

    expect(find.text('Fair play — your stake is back'), findsOneWidget);
    expect(find.textContaining(r'$10.50'), findsOneWidget);
    expect(find.text('See the game →'), findsOneWidget);
  });

  /// Dismissing marks it read, and that is what makes it stop — so it survives
  /// a reload if they never saw it, and never comes back once they have.
  testWidgets('a refund already read is not announced again', (tester) async {
    await _pump(tester, [_refund(read: true)]);

    expect(find.text('Fair play — your stake is back'), findsNothing);
  });

  testWidgets('nothing at all when there is no refund', (tester) async {
    await _pump(tester, [_other()]);

    expect(find.byType(SizedBox), findsWidgets);
    expect(find.text('Fair play — your stake is back'), findsNothing);
  });

  testWidgets('an empty feed renders nothing', (tester) async {
    await _pump(tester, []);

    expect(find.text('Fair play — your stake is back'), findsNothing);
  });
}
