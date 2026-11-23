import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/support/support_chat.dart';

void main() {
  test('the chat button shows on the landing, lobby, wallet and settings', () {
    for (final path in [
      '/',
      '/welcome',
      '/@me/wallet',
      '/wallet/deposit',
      '/wallet/withdraw/12',
      '/settings',
      '/settings/security',
    ]) {
      expect(isSupportBubbleLocation(path), isTrue, reason: path);
    }
  });

  test('and stays out of play: a game, the puzzles, a tournament board', () {
    for (final path in [
      '/9je9uqI5',
      '/play',
      '/puzzles',
      '/puzzles/42',
      '/tournament/7',
      '/tournaments',
      '/@me',
      '/@me/games',
      '/@zoe/wallet',
      '/watch',
    ]) {
      expect(isSupportBubbleLocation(path), isFalse, reason: path);
    }
  });

  test('the widget is served from our own support host', () {
    expect(supportChatOrigin, 'https://support.playinchess.com');
    expect(supportChatWebsiteToken, isNotEmpty);
  });
}
