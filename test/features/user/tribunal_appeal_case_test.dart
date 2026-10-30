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

/// An appeal, as the reviewer seated on it sees it (EG-670).
///
/// The server has sent both halves since EG-250 and EG-572: appealOfCaseId,
/// because "the panel needs to know it is re-hearing a decided case rather
/// than opening a fresh one — the question in front of them is different, and
/// so is the bar", and statement, the appellant's own evidence, which goes
/// only to a reviewer on that panel. The client's model carried neither, so a
/// moderator voted on a re-hearing as if it were a first accusation and never
/// read the 40 characters the appellant was required to write.
const _user = User(id: 1, email: 'me@example.com', nickname: 'me');

const _statement =
    'The preparation file predates the game by a month, and I can show it.';

TribunalCase _appealCase({int? appealOf = 1531, String? statement}) =>
    TribunalCase(
      id: 1600,
      type: .engineAssistance,
      title: 'Engine assistance',
      stake: 10,
      accusedMasked: 'w*****4',
      evidence: '94% engine match across 4 games',
      votesIn: 2,
      votesNeeded: 5,
      closesAt: DateTime.now().add(const Duration(hours: 20)),
      canReview: true,
      hasVoted: false,
      appealOfCaseId: appealOf,
      statement: statement,
    );

Future<void> _pumpTab(WidgetTester tester, List<TribunalCase> cases) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _user),
        openCasesProvider.overrideWith((ref) async => cases),
        verdictArchiveProvider.overrideWith(() => _StubArchive(const [])),
        moderatorStatusProvider.overrideWith(
          (ref) async => demoModeratorStatus,
        ),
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

/// Opens the vote box on the only reviewable case on screen.
Future<void> _review(WidgetTester tester) async {
  final review = find.text('Review case');

  await tester.ensureVisible(review.first);
  await tester.tap(review.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an appeal says on its card that it is a re-hearing', (
    tester,
  ) async {
    await _pumpTab(tester, [_appealCase()]);

    expect(find.textContaining('Re-hearing of case #1531'), findsOneWidget);
  });

  testWidgets('an ordinary case says nothing of the kind', (tester) async {
    await _pumpTab(tester, [_appealCase(appealOf: null)]);

    expect(find.textContaining('Re-hearing'), findsNothing);
  });

  testWidgets('the reviewer reads what the appellant added', (tester) async {
    await _pumpTab(tester, [_appealCase(statement: _statement)]);

    await _review(tester);

    expect(find.text('What the appellant added'), findsOneWidget);
    expect(find.text(_statement), findsOneWidget);
  });

  testWidgets(
    'a viewer the server sent no statement to sees no empty section',
    (tester) async {
      // The server withholds the statement from anyone not seated on the panel
      // (EG-572), so null here means "not yours to read" — a label with nothing
      // under it would say the appellant wrote nothing.
      await _pumpTab(tester, [_appealCase()]);

      await _review(tester);

      expect(find.text('What the appellant added'), findsNothing);
    },
  );

  test('the open-case model carries both fields to the entity', () {
    const model = TribunalCaseModel(
      id: 1600,
      type: .ENGINE_ASSISTANCE,
      title: 'Engine assistance',
      accusedMasked: 'w*****4',
      votesIn: 2,
      votesNeeded: 5,
      closesAt: 1700000000000,
      canReview: true,
      hasVoted: false,
      appealOfCaseId: 1531,
      statement: _statement,
    );

    final entity = tribunalCaseModelToEntity(model);

    expect(entity.appealOfCaseId, 1531);
    expect(entity.statement, _statement);
  });
}

class _StubArchive extends VerdictArchive {
  _StubArchive(this._cases);

  final List<TribunalResolvedCase> _cases;

  @override
  Future<TribunalArchivePage> build() async =>
      TribunalArchivePage(items: _cases, hasMore: false);
}
