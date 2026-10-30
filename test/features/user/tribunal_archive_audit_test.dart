import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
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

/// What the public archive is a record of, and did not say (EG-671).
///
/// Three fields the server sends for exactly this screen: timedOut, because
/// `total` counts only sealed votes and "without this flag beside it, a reader
/// has no way to tell that from a panel of two"; overturnedByCaseId and
/// appealOfCaseId, so a correction leads to the case that made it; and the
/// game, whose DTO says in writing it is "for the archive and the lockout
/// screen" while only the lockout screen drew it.
const _user = User(id: 1, email: 'me@example.com', nickname: 'me');

TribunalResolvedCase _row({
  bool isTimedOut = false,
  int? appealOf,
  int? overturnedBy,
  TribunalCaseGame? game,
}) => TribunalResolvedCase(
  id: 1531,
  type: .engineAssistance,
  title: 'Engine assistance',
  accused: 'winged004',
  resolvedAt: DateTime(2026, 6, 16),
  verdict: .guilty,
  penaltySummary: '−40 reputation · permanent lock',
  evidence: 'Average engine match 96% across 4 recent rated games',
  agree: 2,
  total: 2,
  panel: const [
    TribunalPanelist(
      nickname: 'silentrook88',
      accuracyPct: 96,
      vote: .guilty,
      rationale: 'The engine lines match move for move across the game.',
    ),
    TribunalPanelist(
      nickname: 'mate_in_won',
      accuracyPct: 91,
      vote: .guilty,
      rationale: 'Same conclusion from the move times alone.',
    ),
  ],
  timedOut: isTimedOut,
  appealOfCaseId: appealOf,
  overturnedAt: overturnedBy == null ? null : DateTime(2026, 6, 19),
  overturnedByCaseId: overturnedBy,
  game: game,
);

final _game = TribunalCaseGame(
  gameId: 'g-4087',
  roundNumber: 1,
  opponentNickname: 'frosted_bishop',
  timeBase: 300000,
  timeIncrement: 0,
  stake: 10,
  playedAt: DateTime(2026, 6, 14, 10, 30),
);

/// The tab behind a real router, so a link's address is what the test reads.
Future<void> _pump(WidgetTester tester, TribunalResolvedCase row) async {
  final router = GoRouter(
    initialLocation: '/@me/tribunal',
    routes: [
      GoRoute(
        path: '/@me/:tab',
        builder: (_, state) => Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 560,
              child: Column(
                children: [
                  Text('case=${state.uri.queryParameters['case'] ?? '-'}'),
                  const TribunalTab(),
                ],
              ),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/game/:id',
        builder: (_, state) => Text('replay ${state.pathParameters['id']}'),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _user),
        openCasesProvider.overrideWith((ref) async => const <TribunalCase>[]),
        verdictArchiveProvider.overrideWith(() => _StubArchive([row])),
        moderatorStatusProvider.overrideWith(
          (ref) async => demoModeratorStatus,
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// Expands the archive row, which is what carries the body.
Future<void> _expand(WidgetTester tester) async {
  final head = find.text('Engine assistance');

  await tester.ensureVisible(head.first);
  await tester.tap(head.first);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a verdict the clock decided says so beside its count', (
    tester,
  ) async {
    await _pump(tester, _row(isTimedOut: true));

    expect(find.text('2 of 2 agreed'), findsOneWidget);
    expect(find.textContaining('timed out'), findsOneWidget);
  });

  testWidgets('a panel that finished carries no such mark', (tester) async {
    await _pump(tester, _row());

    expect(find.textContaining('timed out'), findsNothing);
  });

  testWidgets('the overturned mark leads to the appeal that overturned it', (
    tester,
  ) async {
    await _pump(tester, _row(overturnedBy: 1600));

    await _tapText(tester, find.text('Overturned on appeal'));

    expect(find.text('case=1600'), findsOneWidget);
  });

  testWidgets('an appeal row leads back to the case it re-heard', (
    tester,
  ) async {
    await _pump(tester, _row(appealOf: 1400));

    await _expand(tester);
    await _tapText(tester, find.textContaining('Re-hearing of case #1400'));

    expect(find.text('case=1400'), findsOneWidget);
  });

  testWidgets('the expanded verdict shows the game it was about', (
    tester,
  ) async {
    await _pump(tester, _row(game: _game));

    await _expand(tester);

    expect(find.textContaining('g-4087'), findsOneWidget);
    expect(find.textContaining('frosted_bishop'), findsOneWidget);

    await _tapText(tester, find.text('Replay'));

    expect(find.text('replay g-4087'), findsOneWidget);
  });

  testWidgets('a case the server named no game for shows no game row', (
    tester,
  ) async {
    await _pump(tester, _row());

    await _expand(tester);

    expect(find.text('Replay'), findsNothing);
  });

  test('the archive model carries the timeout flag to the entity', () {
    const model = TribunalResolvedCaseModel(
      id: 1531,
      type: .ENGINE_ASSISTANCE,
      title: 'Engine assistance',
      accused: 'winged004',
      resolvedAt: 1781296800000,
      verdict: .GUILTY,
      penaltySummary: '−40 reputation',
      agree: 2,
      total: 2,
      panel: [],
      timedOut: true,
    );

    expect(tribunalResolvedCaseModelToEntity(model).timedOut, isTrue);
  });
}

class _StubArchive extends VerdictArchive {
  _StubArchive(this._cases);

  final List<TribunalResolvedCase> _cases;

  @override
  Future<TribunalArchivePage> build() async =>
      TribunalArchivePage(items: _cases, hasMore: false);
}
