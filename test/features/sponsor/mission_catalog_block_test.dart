import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/brand_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/mission_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/api/sponsor_api.dart';
import 'package:playchess2earn/src/features/sponsor/data/repositories/sponsor_repository_impl.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/mission_catalog_block.dart';

import 'sponsor_fakes.dart';

/// The catalog a visitor sees on /sponsors before registering anything.
void main() {
  testWidgets('draws the groups in the mockup order with their trigger code', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository()..nextCatalog = _catalog);

    expect(find.byKey(E2eKeys.sponsorCatalog), findsOneWidget);
    expect(find.text('Mission catalog'), findsOneWidget);
    expect(
      find.text(
        'Fixed templates: a brand sets the budget and limits, never what is counted.',
      ),
      findsOneWidget,
    );

    final order = [
      for (final category in [
        'PRESENCE',
        'AUDIENCE',
        'SKILL',
        'BRAND',
        'ADVOCACY',
      ])
        tester.getTopLeft(find.byKey(E2eKeys.sponsorCatalogGroup(category))).dx,
    ];

    expect(order, [...order]..sort());
    expect(find.text('Presence'), findsOneWidget);
    expect(find.text('Audience'), findsOneWidget);
    expect(find.text('Skill · off-board'), findsOneWidget);
    expect(find.text('Brand actions'), findsOneWidget);
    expect(find.text('Advocacy'), findsOneWidget);

    expect(find.text('tournament.finished'), findsOneWidget);
    expect(find.text('spectate.minutes'), findsOneWidget);
    expect(find.text('quiz.passed'), findsOneWidget);
  });

  testWidgets('a row says its title, then reward · cap / player', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository()..nextCatalog = _catalog);

    expect(find.text('Join and finish the tournament'), findsOneWidget);
    expect(find.text('Watch 10 minutes of the tournament'), findsOneWidget);
    expect(find.text('◎ cash · 1 / player'), findsNWidgets(4));
    expect(find.text('promo code · 1 / player'), findsOneWidget);
  });

  testWidgets('a template or category this build does not know is skipped', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeSponsorRepository()
        ..nextCatalog = [
          ..._catalog,
          const MissionTemplateOption(
            template: .unknown,
            category: 'AUDIENCE',
            trigger: 'MYSTERY',
          ),
          const MissionTemplateOption(
            template: .solvePuzzle,
            category: 'GALAXY',
            trigger: 'PUZZLE_SOLVED',
          ),
        ],
    );

    expect(find.text('mystery'), findsNothing);
    expect(find.text('puzzle.solved'), findsNothing);
    expect(find.byKey(E2eKeys.sponsorCatalogGroup('GALAXY')), findsNothing);
  });

  testWidgets('a reward kind this build does not know, or none, is skipped '
      'rather than shown as cash', (tester) async {
    await _pump(
      tester,
      FakeSponsorRepository()
        ..nextCatalog = [
          ..._catalog,
          const MissionTemplateOption(
            template: .playGames,
            category: 'PRESENCE',
            trigger: 'GAME_PLAYED',
            reward: 'RAFFLE',
          ),
          const MissionTemplateOption(
            template: .newsletterOptIn,
            category: 'BRAND',
            trigger: 'NEWSLETTER_OPT_IN',
          ),
        ],
    );

    expect(find.text('◎ cash · 1 / player'), findsNWidgets(4));
    expect(find.text('promo code · 1 / player'), findsOneWidget);
  });

  testWidgets('the never-in-the-catalog list sits under the groups', (
    tester,
  ) async {
    await _pump(tester, FakeSponsorRepository()..nextCatalog = _catalog);

    expect(find.byKey(E2eKeys.sponsorBanList), findsOneWidget);
  });

  testWidgets('a failed load says so and a retry reads it again', (
    tester,
  ) async {
    final repository = FakeSponsorRepository()
      ..nextCatalog = _catalog
      ..failWith = Exception('down');

    await _pump(tester, repository);

    expect(find.text("Couldn't load the catalog"), findsOneWidget);
    expect(find.text('tournament.finished'), findsNothing);

    repository.failWith = null;

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(find.text("Couldn't load the catalog"), findsNothing);
    expect(find.text('tournament.finished'), findsOneWidget);
    expect(repository.catalogCalls, 2);
  });

  test(
    'the public client asks for it, the signed-in one is never used',
    () async {
      final adapter = _Recorder();
      final publicDio = Dio()..httpClientAdapter = adapter;
      final authorizedDio = Dio()..httpClientAdapter = _Recorder(isFatal: true);
      final repository = SponsorRepositoryImpl(
        api: SponsorApi(publicDio, baseUrl: 'https://api.example.com'),
        brandApi: BrandApi(authorizedDio, baseUrl: 'https://api.example.com'),
        missionApi: MissionApi(
          authorizedDio,
          baseUrl: 'https://api.example.com',
        ),
      );

      final catalog = await repository.missionCatalog();

      expect(adapter.paths, ['/sponsors/mission-templates']);
      expect(catalog.single.template, MissionTemplateKind.watchMinutes);
      expect(catalog.single.trigger, 'SPECTATE_MINUTES');
      expect(catalog.single.reward, 'CASH');
      expect(catalog.single.capPerPlayer, 1);
    },
  );
}

class _Recorder implements HttpClientAdapter {
  _Recorder({this.isFatal = false});

  final bool isFatal;
  final paths = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (isFatal) {
      throw StateError('the signed-in client must not be used');
    }

    paths.add(options.uri.path);

    return ResponseBody.fromString(
      '[{"template":"WATCH_MINUTES","category":"AUDIENCE","integrity":"OFF_BOARD",'
      '"trigger":"SPECTATE_MINUTES","reward":"CASH","capPerPlayer":1}]',
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _catalog = [
  MissionTemplateOption(
    template: .finishEvent,
    category: 'PRESENCE',
    trigger: 'TOURNAMENT_FINISHED',
    reward: 'CASH',
    capPerPlayer: 1,
  ),
  MissionTemplateOption(
    template: .watchMinutes,
    category: 'AUDIENCE',
    defaultThreshold: 10,
    trigger: 'SPECTATE_MINUTES',
    reward: 'CASH',
    capPerPlayer: 1,
  ),
  MissionTemplateOption(
    template: .puzzleStreak,
    category: 'SKILL',
    defaultThreshold: 3,
    trigger: 'PUZZLE_STREAK',
    reward: 'CASH',
    capPerPlayer: 1,
  ),
  MissionTemplateOption(
    template: .brandQuiz,
    category: 'BRAND',
    trigger: 'QUIZ_PASSED',
    reward: 'PROMO_CODE',
    capPerPlayer: 1,
  ),
  MissionTemplateOption(
    template: .bringAFriend,
    category: 'ADVOCACY',
    trigger: 'REFERRAL_ACTIVATED',
    reward: 'CASH',
    capPerPlayer: 1,
  ),
];

Future<void> _pump(
  WidgetTester tester,
  FakeSponsorRepository repository,
) async {
  tester.view.physicalSize = const Size(2400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [sponsorRepositoryProvider.overrideWith((ref) => repository)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: MissionCatalogBlock()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}
