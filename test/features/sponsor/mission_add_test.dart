import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/mission_add_dialog.dart';

import 'sponsor_fakes.dart';

/// Buying a mission that pays a code rather than money.
///
/// The two are not two settings of one thing. A code mission never touches
/// escrow — its ceiling is the size of the pool the brand pasted in — so a form
/// that asked for a budget would reserve money that is never spent, and one
/// that let the pool be empty would sell a mission that can never pay.
void main() {
  testWidgets('a code mission asks for codes instead of a budget', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository()..nextTemplates = _catalog);

    await _chooseQuiz(tester);

    expect(find.text('Your codes'), findsOneWidget);
    expect(find.text('Mission budget'), findsNothing);
    expect(find.text('Reward each'), findsNothing);
    // And it says the copy waits for a person before anybody sees it.
    expect(
      find.textContaining('Someone on our team reads what you write'),
      findsOneWidget,
    );
  });

  testWidgets('an empty pool is refused before anything is bought', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()..nextTemplates = _catalog;

    await _pump(tester, repository);

    await _chooseQuiz(tester);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Paste at least one code.'), findsOneWidget);
    expect(repository.nextMissions, isEmpty);
  });

  testWidgets('the pasted pool travels, one code per line', (tester) async {
    final repository = FakeSponsorRepository()..nextTemplates = _catalog;

    await _pump(tester, repository);

    await _chooseQuiz(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'Your codes'),
      'NW-1\nNW-2\n\nNW-3',
    );

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    // Blank lines are not codes.
    expect(repository.lastPromoCodes, ['NW-1', 'NW-2', 'NW-3']);
  });

  testWidgets('the dialog shows the never-in-the-catalog list, not one line', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository()..nextTemplates = _catalog);

    expect(find.byKey(E2eKeys.sponsorBanList), findsOneWidget);
    expect(find.text('“Win 2 games in a row”'), findsOneWidget);
    expect(
      find.textContaining('that is a fair-play rule, not a setting'),
      findsNothing,
    );
  });

  testWidgets('a campaign with a youth event cannot buy a money mission', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()..nextTemplates = _catalog;

    await _pump(tester, repository);

    repository.failWith = DioException(
      requestOptions: RequestOptions(path: '/missions'),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: '/missions'),
        statusCode: 409,
        data: {'error': 'SPONSOR_YOUTH_MONEY_MISSION', 'message': 'nope'},
      ),
    );

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        "This campaign has a youth event, so it can't run money missions.",
      ),
      findsOneWidget,
    );
    expect(find.text('Could not add that mission.'), findsNothing);
  });

  testWidgets('a 400 with a sentence of its own shows that sentence', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()..nextTemplates = _catalog;

    await _pump(tester, repository);

    repository.failWith = DioException(
      requestOptions: RequestOptions(path: '/missions'),
      response: Response<dynamic>(
        requestOptions: RequestOptions(path: '/missions'),
        statusCode: 400,
        data: {'message': 'That event is not in this campaign'},
      ),
    );

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('That event is not in this campaign'), findsOneWidget);
    expect(find.text('Could not add that mission.'), findsNothing);
  });

  testWidgets('any other failure keeps the generic sentence', (tester) async {
    final repository = FakeSponsorRepository()..nextTemplates = _catalog;

    await _pump(tester, repository);

    repository.failWith = Exception('offline');

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Could not add that mission.'), findsOneWidget);
  });

  testWidgets('a money mission still asks for money', (tester) async {
    await _pump(tester, FakeSponsorRepository()..nextTemplates = _catalog);

    expect(find.text('Reward each'), findsOneWidget);
    expect(find.text('Mission budget'), findsOneWidget);
    expect(find.text('Your codes'), findsNothing);
  });
}

const _catalog = [
  MissionTemplateOption(
    template: .watchMinutes,
    category: 'AUDIENCE',
    defaultThreshold: 10,
    isThresholdSettable: true,
    isAvailable: true,
  ),
  MissionTemplateOption(
    template: .brandQuiz,
    category: 'BRAND',
    isAvailable: true,
    paysCode: true,
    needsReview: true,
  ),
];

/// Opens the template picker and takes the quiz entry out of it.
Future<void> _chooseQuiz(WidgetTester tester) async {
  await tester.tap(find.text('Watch 10 minutes of the tournament'));
  await tester.pumpAndSettle();

  // The open menu draws the option a second time; the last one is the item.
  await tester.tap(find.text('Answer a quiz about your brand').last);
  await tester.pumpAndSettle();
}

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showMissionAddDialog(
                    context,
                    slug: 'nordwing',
                    campaignId: 1,
                    events: const [],
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}
