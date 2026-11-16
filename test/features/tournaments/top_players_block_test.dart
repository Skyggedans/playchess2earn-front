import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/top_players_block.dart';

/// The lobby's top-players card ends its header in a "›" (lobby-side.jsx):
/// ten rows are a teaser, and the arrow is the way to the whole ranking.
void main() {
  testWidgets('the header arrow opens the full ranking', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(
            body: SingleChildScrollView(child: TopPlayersBlock()),
          ),
        ),
        GoRoute(
          path: '/players',
          builder: (_, _) => const Scaffold(body: Text('players page')),
        ),
      ],
    );

    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          tournamentLeaderboardProvider.overrideWith(
            (ref, speed) async => const <TournamentLeaderRow>[],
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

    await tester.pump();

    final arrow = find.byTooltip('Full ranking');

    expect(arrow, findsOneWidget);
    // A tap target, not a glyph.
    expect(tester.getSize(arrow).height, greaterThanOrEqualTo(32));

    await tester.tap(arrow);
    await tester.pumpAndSettle();

    expect(find.text('players page'), findsOneWidget);
  });
}
