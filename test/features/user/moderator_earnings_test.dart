import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/data/mappers/tribunal_mapper.dart';
import 'package:playchess2earn/src/features/user/data/models/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/tribunal_tab.dart';

import 'tribunal_fixtures.dart';

/// What the fine pool paid a moderator this month, on their own card (EG-667).
///
/// The mockup prints it beside the accuracy — "earnings this month $18.50 from
/// the fine pool" (design/profile-tribunal.jsx:37) — and the screen has
/// promised candidates "a share of confirmed-case fines" in writing since it
/// shipped. Until the backend's V150 there was no pool at all and the card said
/// only that one existed.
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
              // Narrow -> single column, so the rail stacks into view.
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
  testWidgets('the status card prints what the fine pool paid this month', (
    tester,
  ) async {
    await _pumpRail(
      tester,
      demoModeratorStatus.copyWith(earningsThisMonthUsd: 18.50),
    );

    expect(
      find.text(
        'Accuracy 94% over 117 reviewed cases · earnings this month \$18.50 '
        'from the fine pool.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a month the pool paid nothing reads as nothing, not as blank', (
    tester,
  ) async {
    // A moderator whose panels have not convicted anybody this month is a
    // normal state, and the figure they are owed is a real $0.00 — saying so is
    // the difference between "no fines were confirmed" and a card that lost its
    // sentence.
    await _pumpRail(
      tester,
      demoModeratorStatus.copyWith(earningsThisMonthUsd: 0),
    );

    expect(
      find.text(
        'Accuracy 94% over 117 reviewed cases · earnings this month \$0 '
        'from the fine pool.',
      ),
      findsOneWidget,
    );
  });

  test('the status model carries the month\'s earnings to the entity', () {
    const model = TribunalModeratorStatusModel(
      isModerator: true,
      accuracyPct: 94,
      reviewedCount: 117,
      earningsThisMonthUsd: 18.5,
      eligibility: EligibilityModel(
        reputationHave: 95,
        reputationNeed: 90,
        gamesHave: 4101,
        gamesNeed: 500,
        accountAgeMonthsHave: 60,
        accountAgeMonthsNeed: 6,
        calibrationPassed: true,
        calibrationQuestions: 8,
        calibrationPassMark: 6,
        bondHeldUsd: 20,
        bondRequiredUsd: 20,
        meetsAll: true,
      ),
    );

    expect(
      tribunalModeratorStatusModelToEntity(model).earningsThisMonthUsd,
      18.5,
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
