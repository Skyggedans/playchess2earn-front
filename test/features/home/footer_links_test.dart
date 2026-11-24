import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:url_launcher/link.dart';

import '../../support/pump_at.dart';

/// Every entry the footer offers, and whether it leads anywhere.
///
/// The mockup draws all twenty as anchors, but every href in it is `#` with
/// preventDefault. Rendering a pointer over a word that does nothing is the
/// failure this pins — in both directions.
const _live = <String>[
  'Lobby',
  'Create a game',
  'Tournaments',
  'Watch live',
  'Puzzles',
  'Fair-play & anti-cheat',
  'Variants guide',
  'About & mission',
  'Careers',
  'Blog',
  'Contact',
  'Responsible play',
  'AML / KYC',
  'Eligible jurisdictions',
  'Terms of service',
  'Privacy policy',
];

const _dead = <String>['Over-the-board', 'How it works', 'FAQ', 'Press kit'];

Future<List<HomeFooterDestination>> _pump(
  WidgetTester tester, {
  bool isWired = true,
}) async {
  final followed = <HomeFooterDestination>[];

  await pumpAtWidth(
    tester,
    1200,
    SingleChildScrollView(
      child: FooterBlock(onFollow: isWired ? followed.add : null),
    ),
    scope: (shell) => ProviderScope(child: shell),
  );

  return followed;
}

/// Whether [label]'s own text sits inside something that offers a click.
bool _isClickable(WidgetTester tester, String label) => tester
    .widgetList<MouseRegion>(
      find.ancestor(of: find.text(label), matching: find.byType(MouseRegion)),
    )
    .any((region) => region.cursor == SystemMouseCursors.click);

void main() {
  testWidgets('a live entry offers a pointer and a destination', (
    tester,
  ) async {
    final followed = await _pump(tester);

    for (final label in _live) {
      expect(_isClickable(tester, label), isTrue, reason: label);
    }

    await tester.tap(find.text('Watch live'));

    expect(followed, [HomeFooterDestination.watchLive]);
  });

  testWidgets('the legal column leads to the two documents', (tester) async {
    final followed = await _pump(tester);

    await tester.tap(find.text('Terms of service'));
    await tester.tap(find.text('Privacy policy'));

    expect(followed, [
      HomeFooterDestination.terms,
      HomeFooterDestination.privacy,
    ]);
  });

  testWidgets('the variants guide, careers and the blog have pages now', (
    tester,
  ) async {
    final followed = await _pump(tester);

    await tester.tap(find.text('Variants guide'));
    await tester.tap(find.text('Careers'));
    await tester.tap(find.text('Blog'));

    expect(followed, [
      HomeFooterDestination.variantsGuide,
      HomeFooterDestination.careers,
      HomeFooterDestination.blog,
    ]);
  });

  testWidgets('a dead entry is copy, and does not pretend otherwise', (
    tester,
  ) async {
    await _pump(tester);

    for (final label in _dead) {
      expect(_isClickable(tester, label), isFalse, reason: label);
    }
  });

  testWidgets('nothing is live when the page wires nothing', (tester) async {
    // A footer rendered outside the page it anchors into must not offer
    // anchors it cannot follow.
    await _pump(tester, isWired: false);

    for (final label in _live) {
      expect(_isClickable(tester, label), isFalse, reason: label);
    }
  });

  testWidgets('the social chips are our three channels, each a new tab', (
    tester,
  ) async {
    await _pump(tester);

    final expected = {
      'Facebook': 'https://www.facebook.com/playinchess',
      'X': 'https://x.com/playinchess_com',
      'LinkedIn': 'https://www.linkedin.com/company/playinchess/',
    };

    for (final MapEntry(key: label, value: url) in expected.entries) {
      final link = tester.widget<Link>(
        find.ancestor(of: find.text(label), matching: find.byType(Link)),
      );

      expect(link.uri, Uri.parse(url), reason: label);
      expect(link.target, LinkTarget.blank, reason: label);
      expect(_isClickable(tester, label), isTrue, reason: label);
    }

    // The placeholders named channels that do not exist.
    for (final label in ['Discord', 'Telegram', 'Twitch']) {
      expect(find.text(label), findsNothing, reason: label);
    }
  });

  testWidgets('every entry a column names is one of the two lists', (
    tester,
  ) async {
    // Guards the lists above from drifting out of date the next time a column
    // gains an entry.
    await _pump(tester);

    final footer = t.home.footer;

    final labels = [
      footer.lobby,
      footer.createGame,
      footer.tournaments,
      footer.overTheBoard,
      footer.watchLive,
      footer.howItWorks,
      footer.fairPlay,
      footer.variantsGuide,
      footer.puzzles,
      footer.faq,
      footer.aboutMission,
      footer.careers,
      footer.blog,
      footer.pressKit,
      footer.contact,
      footer.terms,
      footer.privacy,
      footer.responsiblePlay,
      footer.amlKyc,
      footer.licensing,
    ];

    expect(labels.toSet(), {..._live, ..._dead});
  });
}
