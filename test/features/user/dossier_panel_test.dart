import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/fair_play_dossier.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/dossier_panel.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/tribunal_tab.dart';

import 'tribunal_fixtures.dart';

const _moderator = User(id: 1, email: 'me@example.com', nickname: 'me');

/// Stubs only the repository boundary and counts the calls, so "the card does
/// not fetch until it is opened" is a claim the test can actually check.
class _RecordingTribunalRepository implements TribunalRepository {
  _RecordingTribunalRepository({this.dossier, this.failure});

  final FairPlayDossier? dossier;
  final Object? failure;
  var dossierCalls = 0;

  @override
  Future<FairPlayDossier> getCaseDossier({required int caseId}) async {
    dossierCalls += 1;

    if (failure != null) throw failure!;

    return dossier!;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

DioException _status(int code) => DioException(
  requestOptions: RequestOptions(path: '/tribunal/cases/1/dossier'),
  response: Response<void>(
    requestOptions: RequestOptions(path: '/tribunal/cases/1/dossier'),
    statusCode: code,
  ),
);

final _dossier = FairPlayDossier(
  nickname: 'k*****r99',
  modelVersion: 3,
  aggregateRisk: 0.746,
  gamesConsidered: 12,
  gamesOverFloor: 4,
  games: [
    FairPlayDossierGame(
      gameId: 'g1',
      roundNumber: 2,
      side: .white,
      playedAt: DateTime(2026, 8, 12),
      variant: .classic,
      speed: .blitz,
      stake: 5,
      recorded: true,
      rating: 1820,
      opponentRating: 1795,
      risk: 0.91,
      contextWeight: 1.25,
      insufficient: false,
      totalPlies: 62,
      scoredPlies: 48,
      criticalPlies: 12,
      signals: const [
        FairPlaySignal(
          name: 'engine_match',
          score: 0.93,
          weight: 0.5,
          plainLanguage: 'Agreed with the engine on the hard moves',
          sampleSize: 12,
        ),
        FairPlaySignal(
          name: 'move_time',
          score: null,
          weight: 0.2,
          plainLanguage: 'Move times were not recorded',
        ),
      ],
    ),
  ],
);

Future<_RecordingTribunalRepository> _pumpTab(
  WidgetTester tester, {
  required List<TribunalCase> openCases,
  required TribunalModeratorStatus moderatorStatus,
  FairPlayDossier? dossier,
  Object? failure,
}) async {
  final repository = _RecordingTribunalRepository(
    dossier: dossier ?? _dossier,
    failure: failure,
  );

  await tester.binding.setSurfaceSize(const Size(600, 2400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _moderator),
        openCasesProvider.overrideWith((ref) async => openCases),
        verdictArchiveProvider.overrideWith(
          () => _StubArchive(demoVerdictArchive),
        ),
        moderatorStatusProvider.overrideWith((ref) async => moderatorStatus),
        tribunalRepositoryProvider.overrideWith((ref) => repository),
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

  return repository;
}

List<TribunalCase> _panelCase({bool canReview = true, bool hasVoted = false}) =>
    [
      TribunalCase(
        id: 1521,
        type: .engineAssistance,
        title: 'Engine assistance',
        stake: 50,
        accusedMasked: 'k*****r99',
        evidence: '94% engine match across 4 games',
        votesIn: 3,
        votesNeeded: 5,
        closesAt: DateTime.now().add(const Duration(hours: 14)),
        canReview: canReview,
        hasVoted: hasVoted,
      ),
    ];

void main() {
  // The whole point of gating on the client: a moderator scrolling a queue of
  // open cases must cost zero requests until they open one.
  testWidgets('a case that is merely on screen fetches nothing', (
    tester,
  ) async {
    final repository = await _pumpTab(
      tester,
      openCases: _panelCase(),
      moderatorStatus: demoModeratorStatus,
    );

    expect(find.text('Detector working'), findsOneWidget);
    expect(find.byType(DossierPanel), findsNothing);
    expect(repository.dossierCalls, 0);
  });

  testWidgets('opening it fetches once and shows the numbers', (tester) async {
    final repository = await _pumpTab(
      tester,
      openCases: _panelCase(),
      moderatorStatus: demoModeratorStatus,
    );

    await tester.tap(find.text('Detector working'));
    await tester.pumpAndSettle();

    expect(repository.dossierCalls, 1);
    expect(find.textContaining('Combined risk 74.6%'), findsOneWidget);
    expect(find.text('Model v3'), findsOneWidget);
    expect(find.text('12 games measured · 4 over the floor'), findsOneWidget);
    expect(
      find.text('Agreed with the engine on the hard moves'),
      findsOneWidget,
    );
    // The sample size rides beside the score, never behind a tooltip.
    expect(find.text('on 12 moves'), findsOneWidget);
    expect(find.text('sample not recorded'), findsOneWidget);
  });

  testWidgets('a reviewer who already sealed a vote can still read it', (
    tester,
  ) async {
    await _pumpTab(
      tester,
      openCases: _panelCase(canReview: false, hasVoted: true),
      moderatorStatus: demoModeratorStatus,
    );

    expect(find.text('Detector working'), findsOneWidget);
  });

  testWidgets('a moderator not on this panel is never offered it', (
    tester,
  ) async {
    final repository = await _pumpTab(
      tester,
      openCases: _panelCase(canReview: false),
      moderatorStatus: demoModeratorStatus,
    );

    expect(find.text('Detector working'), findsNothing);
    expect(repository.dossierCalls, 0);
  });

  testWidgets('a non-moderator is never offered it either', (tester) async {
    final repository = await _pumpTab(
      tester,
      openCases: _panelCase(),
      moderatorStatus: demoEligibleNonModerator,
    );

    expect(find.text('Detector working'), findsNothing);
    expect(repository.dossierCalls, 0);
  });

  // "We measured nothing" and "we measured and found nothing" are different
  // answers, and a panel must not confuse them.
  testWidgets('a 404 says there are no measurements, not that there is a bug', (
    tester,
  ) async {
    await _pumpTab(
      tester,
      openCases: _panelCase(),
      moderatorStatus: demoModeratorStatus,
      failure: _status(404),
    );

    await tester.tap(find.text('Detector working'));
    await tester.pumpAndSettle();

    expect(
      find.text('No fair-play measurements for this account'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('any other failure offers a retry', (tester) async {
    await _pumpTab(
      tester,
      openCases: _panelCase(),
      moderatorStatus: demoModeratorStatus,
      failure: _status(500),
    );

    await tester.tap(find.text('Detector working'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load the detector working"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}

/// One fixed page, so the paged notifier can be overridden with a known
/// answer and nothing asks for a second one (EG-657).
class _StubArchive extends VerdictArchive {
  _StubArchive(this._cases);

  final List<TribunalResolvedCase> _cases;

  @override
  Future<TribunalArchivePage> build() async =>
      TribunalArchivePage(items: _cases, hasMore: false);
}
