import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/legal/integration/pages.dart';

import '../../support/pump_at.dart';

/// The two documents, each with the copy that names it and the sections it
/// promises.
final _documents = <(String, Widget, String, List<LegalSection>)>[
  ('terms', const TermsPage(), t.legal.terms.title, t.legal.terms.sections),
  (
    'privacy',
    const PrivacyPage(),
    t.legal.privacy.title,
    t.legal.privacy.sections,
  ),
];

/// The page at a window of [width]. In a [ProviderScope] because the logo it
/// carries reads the session to decide where it points.
Future<void> _pump(WidgetTester tester, double width, Widget page) =>
    pumpAtWidth(
      tester,
      width,
      page,
      scope: (shell) => ProviderScope(child: shell),
    );

void main() {
  for (final (name, page, title, sections) in _documents) {
    for (final width in const [390.0, 1440.0]) {
      testWidgets('the $name page reads in full at a window of $width', (
        tester,
      ) async {
        await _pump(tester, width, page);

        expect(tester.takeException(), isNull);
        expect(find.text(title), findsOneWidget);

        // A draft has to say so, and say how old it is.
        expect(find.text(t.legal.draftTitle), findsOneWidget);
        expect(find.text(t.legal.lastUpdated), findsOneWidget);
        expect(find.textContaining('2026-11-24'), findsOneWidget);

        expect(sections, isNotEmpty);

        for (final section in sections) {
          expect(find.text(section.heading), findsOneWidget);

          for (final paragraph in section.body) {
            expect(find.text(paragraph), findsOneWidget);
          }
        }

        // Back is the browser button, never an in-app link.
        expect(find.textContaining('Back to'), findsNothing);
      });
    }

    testWidgets('the $name page keeps a readable column on a wide window', (
      tester,
    ) async {
      await _pump(tester, 1440, page);

      final column = tester.getSize(find.text(sections.first.body.first));

      // A paragraph running the whole width of a desktop window is unreadable;
      // a measure in the region of 70 characters is the target.
      expect(column.width, lessThanOrEqualTo(760));
      expect(column.width, greaterThan(400));
    });

    testWidgets('the $name page fits a phone with its gutters', (tester) async {
      await _pump(tester, 390, page);

      // Window pixels throughout: a 390 phone keeps a 16px gutter each side.
      final paragraph = tester.getRect(find.text(sections.first.body.first));

      expect(paragraph.left, greaterThanOrEqualTo(16));
      expect(paragraph.right, lessThanOrEqualTo(390 - 16));
    });
  }

  test('the two documents name the support address the footers write to', () {
    expect(
      t.legal.terms.sections.last.body.join(),
      contains('info@playinchess.com'),
    );
    expect(
      t.legal.privacy.sections.last.body.join(),
      contains('info@playinchess.com'),
    );
  });

  /// Paid AI game analysis (EG-794, EG-807): the policy names what goes to the
  /// AI provider and who that is, and the terms say what a credit buys.
  test('the documents describe the paid AI game analysis', () {
    final privacy = t.legal.privacy.sections
        .expand((section) => section.body)
        .join(' ');
    final terms = t.legal.terms.sections;

    expect(privacy, contains('Anthropic'));
    expect(privacy, contains('AI analysis'));
    expect(
      terms.map((section) => section.heading),
      contains(contains('AI game analysis')),
    );
    expect(
      terms
          .firstWhere((section) => section.heading.contains('AI game analysis'))
          .body
          .join(' '),
      allOf(
        contains('credit'),
        contains('10 questions'),
        contains('not refundable'),
      ),
    );
  });

  group('the paid-mode fair-play checks (EG-825)', () {
    List<String> paragraphs(List<LegalSection> sections) =>
        sections.expand((section) => section.body).toList();

    test('the privacy policy says what a paid move carries, why, and how '
        'consent is withdrawn', () {
      final privacy = paragraphs(t.legal.privacy.sections);

      expect(
        privacy.where((p) => p.contains('paid puzzle') && p.contains('focus')),
        isNotEmpty,
      );
      expect(privacy.where((p) => p.contains('keystrokes')), isNotEmpty);
      expect(
        privacy.where(
          (p) => p.contains('Settings → Privacy') && p.contains('withdraw'),
        ),
        isNotEmpty,
      );
    });

    test('the terms say paid puzzle winnings follow a fair-play review and '
        'need consent', () {
      final terms = paragraphs(t.legal.terms.sections);

      expect(
        terms.where((p) => p.contains('credited after a fair-play review')),
        isNotEmpty,
      );
      expect(
        terms.where((p) => p.contains('consent') && p.contains('paid')),
        isNotEmpty,
      );
    });
  });
}
