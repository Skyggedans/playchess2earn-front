import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/config/startup_configuration.dart';

void main() {
  group('configurationFault', () {
    /// EG-369: a web build made without `--dart-define-from-file=config.json`
    /// bakes in an empty `baseUrl`, every call becomes a relative URL to the
    /// page's own origin, and the app boots into a product that can never
    /// reach anything.
    test('an empty base URL is a fault', () {
      expect(configurationFault(baseUrl: ''), isNotNull);
    });

    test('so is one that is only blanks', () {
      expect(configurationFault(baseUrl: '   '), isNotNull);
    });

    /// A host with no scheme is relative too — `Uri.parse('localhost:8080')`
    /// resolves against the page, exactly as an empty string does, so the
    /// typo has to fail the same way rather than one symptom later.
    test('so is a host with no scheme', () {
      expect(configurationFault(baseUrl: 'localhost:8080'), isNotNull);
    });

    test('names what is wrong and what to do about it', () {
      final fault = configurationFault(baseUrl: '');

      expect(fault, contains('baseUrl'));
      expect(fault, contains('config.json'));
    });

    test('a real base URL is no fault', () {
      expect(configurationFault(baseUrl: 'http://localhost:8080'), isNull);
      expect(configurationFault(baseUrl: 'https://playchess2earn.com'), isNull);
    });
  });

  group('ConfigurationErrorApp', () {
    testWidgets('states the fault rather than booting the app', (tester) async {
      await tester.pumpWidget(
        const ConfigurationErrorApp(fault: 'baseUrl is empty.'),
      );

      expect(find.textContaining('baseUrl is empty.'), findsOneWidget);
    });

    /// It has to be readable on the narrowest window we support — a screen
    /// that overflows while explaining a misconfiguration explains nothing.
    testWidgets('fits a phone window', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;

      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const ConfigurationErrorApp(fault: 'baseUrl is empty.'),
      );

      expect(tester.takeException(), isNull);
    });
  });
}
