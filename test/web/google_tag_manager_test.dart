import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Google Tag Manager on the web client (EG-828).
///
/// Presence checks, like the boot reporter's: `web/index.html` is served as it
/// stands, and nothing in Dart would notice the container gone.
void main() {
  late String index;

  setUpAll(() {
    index = File('web/index.html').readAsStringSync();
  });

  test('the page loads the GTM-M67CXT86 container', () {
    expect(index, contains("'https://www.googletagmanager.com/gtm.js?id='"));
    expect(index, contains("'GTM-M67CXT86'"));
  });

  test('it starts the tag the way GA4 setup gives it, with gtag js', () {
    // The tag's config lives on Google's side; the page only has to open the
    // dataLayer and send the `js` start command before the loader arrives.
    expect(index, contains('window.dataLayer = window.dataLayer || [];'));
    expect(index, contains("gtag('js', new Date());"));
  });

  test('only the production host loads it, so local runs send nothing', () {
    expect(index, contains(r'/^(www\.)?playinchess\.com$/'));
  });

  test('a browser marked with ?internal=1 sends its hits as internal traffic, '
      'before the loader arrives (EG-871)', () {
    final mark = index.indexOf("get('internal')");
    final set = index.indexOf("gtag('set', { traffic_type: 'internal' });");

    expect(mark, isNot(-1));
    expect(index, contains("localStorage.setItem('pc2e_internal', '1')"));
    expect(index, contains("localStorage.removeItem('pc2e_internal')"));
    expect(set, greaterThan(mark));
    expect(set, lessThan(index.indexOf('gtm.js?id=')));
  });

  test('it is in the head, before the app boots', () {
    final gtm = index.indexOf('GTM-M67CXT86');

    expect(gtm, isNot(-1));
    expect(gtm, lessThan(index.indexOf('</head>')));
  });
}
