import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/support_contact.dart';

void main() {
  const address = 'info@playinchess.com';

  test('every "Contact support" in the app writes to info@', () {
    expect(supportEmail, address);
  });

  test('the legal documents name the same address', () {
    final legal = AppLocale.en.buildSync().legal;

    expect(legal.terms.sections.last.body.join(), contains(address));
    expect(legal.privacy.sections.last.body.join(), contains(address));
  });

  test('no translation still prints the old support mailbox', () {
    final bundles = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.i18n.json'));

    for (final bundle in bundles) {
      expect(
        bundle.readAsStringSync(),
        isNot(contains('support@playchess2earn.com')),
        reason: bundle.path,
      );
    }
  });

  group('web/maintenance.html', () {
    late final String html;

    setUpAll(() {
      html = File('web/maintenance.html').readAsStringSync();
    });

    test('writes to info@', () {
      expect(html, contains('mailto:$address'));
      expect(html, isNot(contains('support@playchess2earn.com')));
    });

    test('links no status page, because none exists', () {
      expect(html, isNot(contains('status.playchess2earn.com')));
    });
  });
}
