import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_destination.dart';

void main() {
  // Every path the server's `linkFor` composes (NotificationLink.kt), and the
  // screen the row's "opens · …" line must name for it.
  const cases = <String, NotificationDestination>{
    '/': .lobby,
    '/g42': .game,
    '/tournament/t1': .tournament,
    '/@me/wallet': .wallet,
    // The Balance tab was merged into the Wallet tab (EG-813); a link the
    // server composed before that still opens the wallet.
    '/@me/balance': .wallet,
    '/wallet/withdraw/9': .withdrawal,
    '/@me/tribunal': .tribunal,
    '/@me/tribunal?case=12': .tribunal,
    '/appeal': .appeal,
    '/@alice': .profile,
    '/settings/payments': .settings,
    '/settings/responsible-play': .settings,
    '/settings/verification': .settings,
    '/brand': .brand,
    '/brand/acme': .brand,
    '/messages': .messages,
    '/messages/5': .messages,
  };

  for (final MapEntry(key: link, value: destination) in cases.entries) {
    test('$link opens the ${destination.name} screen', () {
      expect(NotificationDestination.fromLink(link), destination);
    });
  }

  test('no link, an empty one or a foreign one names no screen', () {
    expect(NotificationDestination.fromLink(null), isNull);
    expect(NotificationDestination.fromLink(''), isNull);
    expect(NotificationDestination.fromLink('https://example.com/x'), isNull);
    expect(NotificationDestination.fromLink('/some/deep/unknown/path'), isNull);
  });
}
