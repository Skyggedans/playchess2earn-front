import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_create_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/usecases/create_tournament_use_case.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_create_dialog.dart';

import 'tournament_fixtures.dart';

/// Keeps what the wizard sent, and answers with [failure] when there is one.
class _RecordingCreate implements CreateTournamentUseCase {
  final List<TournamentDraft> sent = [];
  Object? failure;

  @override
  Future<Tournament> call(TournamentDraft draft) async {
    sent.add(draft);

    final failure = this.failure;

    if (failure != null) throw failure;

    return tournamentFixture();
  }
}

DioException _refused(String code, {int statusCode = 403}) {
  final request = RequestOptions(path: '/tournaments');

  return DioException(
    requestOptions: request,
    response: Response<dynamic>(
      requestOptions: request,
      statusCode: statusCode,
      data: {'error': code, 'message': 'nope'},
    ),
  );
}

Future<TournamentCreateController> _open(
  WidgetTester tester,
  _RecordingCreate create,
) async {
  tester.view.physicalSize = const Size(1000, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        createTournamentUseCaseProvider.overrideWith((ref) => create),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => showTournamentCreateDialog(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();

  final controller = ProviderScope.containerOf(
    tester.element(find.byType(TournamentCreateDialog)),
  ).read(tournamentCreateControllerProvider.notifier);

  controller.setName('Junior Cup');

  await tester.pumpAndSettle();

  return controller;
}

/// Closes the wizard whatever the test did: a dialog left open keeps its route
/// pending, and the runner waits on it for minutes.
Future<void> _close(WidgetTester tester) async {
  if (find.byType(TournamentCreateDialog).evaluate().isEmpty) return;

  Navigator.of(tester.element(find.byType(TournamentCreateDialog))).pop();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Runs [body], then closes the wizard — on a failed expectation too.
Future<void> _run(WidgetTester tester, Future<void> Function() body) async {
  try {
    await body();
  } finally {
    await _close(tester);
  }
}

Future<void> _continue(WidgetTester tester, int times) async {
  for (final _ in Iterable<int>.generate(times)) {
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
  }
}

Finder get _cta => find.descendant(
  of: find.byType(TournamentCreateDialog),
  matching: find.byType(GoldButton),
);

Finder get _switch => find.descendant(
  of: find.byKey(E2eKeys.wizardYouthSwitch),
  matching: find.byType(Switch),
);

void main() {
  testWidgets(
    'the rules step offers a Youth event switch, off by default',
    (tester) => _run(tester, () async {
      final create = _RecordingCreate();

      await _open(tester, create);
      await _continue(tester, 3);

      expect(find.byKey(E2eKeys.wizardYouthSwitch), findsOneWidget);
      expect(find.text('Youth event'), findsOneWidget);
      expect(
        find.text(
          'For junior players: only brands we carry for all ages, and no money '
          'missions.',
        ),
        findsOneWidget,
      );
      expect(tester.widget<Switch>(_switch).value, isFalse);
    }),
  );

  testWidgets(
    'turning it on puts youth in the draft and the review',
    (tester) => _run(tester, () async {
      final create = _RecordingCreate();
      final controller = await _open(tester, create);

      await _continue(tester, 3);
      expect(_switch, findsOneWidget);
      await tester.ensureVisible(_switch);
      await tester.tap(_switch);
      await tester.pumpAndSettle();

      expect(controller.state.isYouth, isTrue);

      await _continue(tester, 1);

      // The review lists it, once, with the answer.
      expect(find.text('Youth event'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);
    }),
  );

  testWidgets(
    'a youth draft is sent as a youth tournament',
    (tester) => _run(tester, () async {
      // Refused, so the wizard stays on the review: a created tournament moves
      // it to a confirmation that never stops animating.
      final create = _RecordingCreate()..failure = Exception('offline');
      final controller = await _open(tester, create);

      controller.setYouth(isYouth: true);
      await tester.pumpAndSettle();
      await _continue(tester, 4);
      await tester.tap(_cta);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(create.sent, hasLength(1));
      expect(create.sent.single.isYouth, isTrue);
    }),
  );

  testWidgets(
    'a brand not carried for all ages is named in the refusal',
    (tester) => _run(tester, () async {
      final create = _RecordingCreate()
        ..failure = _refused('SPONSOR_YOUTH_CATEGORY');
      final controller = await _open(tester, create);

      controller
        ..setYouth(isYouth: true)
        ..selectSponsorBrand(
          sponsorId: 42,
          name: 'NORDWING',
          logoUrl: null,
          accent: '#c9d645',
        );
      await tester.pumpAndSettle();
      await _continue(tester, 4);
      await tester.tap(_cta);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.descendant(
          of: find.byKey(E2eKeys.wizardRefusal),
          matching: find.text(
            "NORDWING can't sponsor a youth event: its category is not carried "
            'for all ages.',
          ),
        ),
        findsOneWidget,
      );
    }),
  );

  testWidgets(
    'a campaign that pays money missions refuses a youth event',
    (tester) => _run(tester, () async {
      final create = _RecordingCreate()
        ..failure = _refused('SPONSOR_YOUTH_MONEY_MISSION');
      final controller = await _open(tester, create);

      controller.setYouth(isYouth: true);
      await tester.pumpAndSettle();
      await _continue(tester, 4);
      await tester.tap(_cta);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
        find.descendant(
          of: find.byKey(E2eKeys.wizardRefusal),
          matching: find.text(
            "This campaign pays money missions, so it can't take a youth event.",
          ),
        ),
        findsOneWidget,
      );
    }),
  );
}
