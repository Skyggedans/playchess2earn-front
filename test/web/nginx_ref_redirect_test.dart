import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A creator's link, `playinchess.com/r/{tag}` (EG-874), is answered by the
/// backend, which logs the click and redirects. The web image serves the
/// Flutter app for every other path, so without this location the link would
/// open the app's not-found page.
void main() {
  late String nginx;

  setUpAll(() {
    nginx = File('nginx.conf').readAsStringSync();
  });

  test('/r/ goes to the backend, ahead of the SPA fallback', () {
    final block = RegExp(
      r'location \^~ /r/ \{[^}]*\}',
    ).firstMatch(nginx)?.group(0);

    expect(block, isNotNull);
    expect(block, contains('proxy_pass http://pc2e_api;'));
    expect(block, contains(r'proxy_set_header Host $host;'));
  });

  test('it passes the country and the referrer the click is logged with', () {
    final block = RegExp(
      r'location \^~ /r/ \{[^}]*\}',
    ).firstMatch(nginx)!.group(0)!;

    expect(
      block,
      contains(r'proxy_set_header CF-IPCountry $http_cf_ipcountry;'),
    );
    expect(block, contains(r'proxy_set_header Referer $http_referer;'));
  });
}
