import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/ring.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/tribunal_tab.dart';

import 'tribunal_fixtures.dart';

/// The card a moderator reads on their first morning (EG-668).
///
/// `accuracyPct` is null until a panel they sat on reaches a verdict — the
/// backend is deliberate about it, and `reviewedCount` is 0 on the same
/// morning. Collapsing both at a `?? 0` drew a ring at 0% under the sentence
/// "Accuracy 0% over 0 reviewed cases", which is a measurement nobody took,
/// on a screen that also publishes "accuracy under 70% slashes your bond".
const _user = User(id: 1, email: 'me@example.com', nickname: 'me');

Future<void> _pumpRail(
  WidgetTester tester,
  TribunalModeratorStatus status,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _user),
        openCasesProvider.overrideWith((ref) async => const <TribunalCase>[]),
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

/// The ring on the moderator's own status card — the only one on the rail.
Ring _statusRing(WidgetTester tester) =>
    tester.widget<Ring>(find.byType(Ring).first);

void main() {
  testWidgets('a moderator with no judged cases is not told they are at 0%', (
    tester,
  ) async {
    await _pumpRail(
      tester,
      demoModeratorStatus.copyWith(
        accuracyPct: null,
        reviewedCount: 0,
        earningsThisMonthUsd: 0,
      ),
    );

    // The card is there — this is a moderator, and they are active.
    expect(find.text('You are an active moderator'), findsOneWidget);

    // But nothing on it claims a measurement. Scoped to the sentences the card
    // writes about this person: "accuracy < 70%" and the bond rule say 0% too,
    // and both are rules rather than readings.
    expect(find.textContaining('Accuracy 0%'), findsNothing);
    expect(find.textContaining('0 reviewed cases'), findsNothing);
    expect(
      find.text(
        'No reviewed cases yet · earnings this month \$0 from the fine pool.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('the ring shows no reading rather than a reading of zero', (
    tester,
  ) async {
    await _pumpRail(
      tester,
      demoModeratorStatus.copyWith(accuracyPct: null, reviewedCount: 0),
    );

    final ring = _statusRing(tester);

    expect(ring.label, '—');
    expect(ring.pct, 0);
    // Green is the colour of a good score; a fresh moderator has no score, and
    // the same green drawn empty is what made 0% read as a bad one.
    expect(ring.color, isNot(Palette.green));
  });

  testWidgets('a reviewer who has only ever abstained is counted, not scored', (
    tester,
  ) async {
    // Abstains are excluded from accuracy and counted in the reviewed total,
    // so null accuracy does NOT mean an empty record — telling this reviewer
    // they have no reviewed cases would be the same false statement the other
    // way round.
    await _pumpRail(
      tester,
      demoModeratorStatus.copyWith(
        accuracyPct: null,
        reviewedCount: 3,
        earningsThisMonthUsd: 0,
      ),
    );

    expect(
      find.text(
        'Accuracy not scored yet over 3 reviewed cases · earnings this month '
        '\$0 from the fine pool.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Accuracy 0%'), findsNothing);
  });

  testWidgets(
    'the ring reads against the threshold the card itself publishes',
    (tester) async {
      // 94% and 70% are the same colour: at the floor the bond still comes back
      // in full, so the reading is not a sanction.
      await _pumpRail(tester, demoModeratorStatus.copyWith(accuracyPct: 70));

      expect(_statusRing(tester).color, Palette.green);
    },
  );

  testWidgets('below it, the ring stops saying the score is a good one', (
    tester,
  ) async {
    // 45% under a green ring, two lines above "accuracy < 70% slashes your
    // bond", was the one place this screen contradicted itself (EG-672).
    await _pumpRail(tester, demoModeratorStatus.copyWith(accuracyPct: 45));

    final ring = _statusRing(tester);

    expect(ring.label, '45%');
    expect(ring.color, isNot(Palette.green));
  });

  testWidgets('the threshold is the one the server shipped, not a literal 70', (
    tester,
  ) async {
    // A bond returned at 80% makes 75% a failing score, and the ring has to
    // move with the config rather than with a number written in the widget.
    await _pumpRail(
      tester,
      demoModeratorStatus.copyWith(
        accuracyPct: 75,
        bond: demoHeldBond.copyWith(returnAccuracyPct: 80),
      ),
    );

    expect(_statusRing(tester).color, isNot(Palette.green));
  });

  testWidgets('a moderator with a record still reads it, ring and all', (
    tester,
  ) async {
    await _pumpRail(
      tester,
      demoModeratorStatus.copyWith(earningsThisMonthUsd: 18.50),
    );

    final ring = _statusRing(tester);

    expect(ring.label, '94%');
    expect(ring.pct, 0.94);
    expect(ring.color, Palette.green);
    expect(
      find.text(
        'Accuracy 94% over 117 reviewed cases · earnings this month \$18.50 '
        'from the fine pool.',
      ),
      findsOneWidget,
    );
  });
}

class _StubArchive extends VerdictArchive {
  _StubArchive(this._cases);

  final List<TribunalResolvedCase> _cases;

  @override
  Future<TribunalArchivePage> build() async =>
      TribunalArchivePage(items: _cases, hasMore: false);
}
