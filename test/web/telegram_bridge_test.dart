import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The Telegram Mini App bridge (EG-849) is loaded for a Telegram launch only,
/// and before the app: `window.Telegram` must exist when Dart first asks for
/// the launch data, while the open web fetches nothing from telegram.org.
void main() {
  late String html;

  setUpAll(() => html = File('web/index.html').readAsStringSync());

  test('the bridge loads only when Telegram launched the page', () {
    final bridge = html.indexOf('telegram.org/js/telegram-web-app.js');

    expect(bridge, isNot(-1));
    expect(html, contains("location.hash.indexOf('tgWebAppData')"));
    expect(html, contains('__telegram__initParams'));
    expect(
      html.lastIndexOf('if (isTelegramLaunch)', bridge),
      isNot(-1),
      reason: 'the script tag must be written behind the launch check',
    );
  });

  test('the bridge is in the head, before the app boots', () {
    final bridge = html.indexOf('telegram.org/js/telegram-web-app.js');

    expect(bridge, lessThan(html.indexOf('</head>')));
    expect(bridge, lessThan(html.indexOf('flutter_bootstrap.js')));
  });
}
