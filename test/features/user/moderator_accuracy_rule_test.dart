import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/tribunal_tab.dart';

import 'tribunal_fixtures.dart';

/// The last two literal elements of the mockup (EG-669).
///
/// The rule about accuracy sits directly under the accuracy figure in the
/// mockup (design/profile-tribunal.jsx:38). In the app it lived on the "Panel
/// integrity" card and inside the bond card — both true, neither beside the
/// number the rule is about, and the one place that states the consequence is
/// a card addressed to candidates rather than to the moderator reading their
/// own score. And the deadline on an open case row (jsx:81) leads with a
/// clock: it is the only thing in that row with a time in it.
const _user = User(id: 1, email: 'me@example.com', nickname: 'me');

const _rule =
    'Careless voting (accuracy < 70%) slashes your bond and removes the badge.';

Future<void> _pumpTab(
  WidgetTester tester, {
  required TribunalModeratorStatus status,
  List<TribunalCase> openCases = const [],
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _user),
        openCasesProvider.overrideWith((ref) async => openCases),
        verdictArchiveProvider.overrideWith(() => _StubArchive(const [])),
        moderatorStatusProvider.overrideWith((ref) async => status),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: 420, child: TribunalTab()),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the bond-slashing rule is on the moderator\'s own card', (
    tester,
  ) async {
    await _pumpTab(tester, status: demoModeratorStatus);

    expect(
      find.descendant(
        of: find.widgetWithText(PfCard, 'You are an active moderator'),
        matching: find.text(_rule),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the rule quotes the accuracy the bond actually comes back at', (
    tester,
  ) async {
    // Interpolated from the bond the server shipped, not restated: config and
    // published sentence drifting apart is a failure this screen has had once.
    await _pumpTab(
      tester,
      status: demoModeratorStatus.copyWith(
        bond: demoHeldBond.copyWith(returnAccuracyPct: 65),
      ),
    );

    expect(
      find.text(
        'Careless voting (accuracy < 65%) slashes your bond and removes the '
        'badge.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a candidate is not shown a rule about a badge they lack', (
    tester,
  ) async {
    await _pumpTab(tester, status: demoEligibleNonModerator);

    expect(find.text(_rule), findsNothing);
  });

  testWidgets('an open case leads its deadline with a clock', (tester) async {
    await _pumpTab(
      tester,
      status: demoModeratorStatus,
      openCases: demoOpenCases().take(1).toList(),
    );

    final deadline = find.textContaining('closes in');
    final clock = find.byIcon(Icons.schedule);

    expect(deadline, findsOneWidget);
    expect(clock, findsOneWidget);

    final iconRect = tester.getRect(clock);
    final textRect = tester.getRect(deadline);

    // Before the text and on its line, as the mockup places it — not simply
    // somewhere in the tree.
    expect(iconRect.right, lessThanOrEqualTo(textRect.left));
    expect((iconRect.center.dy - textRect.center.dy).abs(), lessThan(4));
  });
}

class _StubArchive extends VerdictArchive {
  _StubArchive(this._cases);

  final List<TribunalResolvedCase> _cases;

  @override
  Future<TribunalArchivePage> build() async =>
      TribunalArchivePage(items: _cases, hasMore: false);
}
