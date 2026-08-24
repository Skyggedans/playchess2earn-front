import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_detail_panel.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/player_preview.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'players_fixtures.dart';

const _viewer = User(id: 99, email: 'me@test', nickname: 'me');

Future<ProviderContainer> _pumpRail(WidgetTester tester) async {
  final container = ProviderContainer(
    overrides: [currentUserProvider.overrideWith((ref) async => _viewer)],
  );

  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: 300, child: PlayerDetailRail()),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return container;
}

void main() {
  testWidgets('with nothing selected the rail invites a pick', (tester) async {
    await _pumpRail(tester);

    expect(find.text('Pick a player to see their card here'), findsOneWidget);
    expect(find.byType(PlayerPreview), findsNothing);
  });

  testWidgets('selecting a row fills the rail with that player', (
    tester,
  ) async {
    final container = await _pumpRail(tester);

    container.read(selectedPlayerProvider.notifier).select(player());
    await tester.pumpAndSettle();

    expect(find.byType(PlayerPreview), findsOneWidget);
    expect(find.text('winged004'), findsOneWidget);
    // Unlike the hover card, this one keeps its actions: it stays put, so they
    // are reachable rather than something to chase.
    expect(find.text('Challenge'), findsOneWidget);
    expect(find.text('View full profile'), findsOneWidget);
  });

  testWidgets('closing the rail clears the selection', (tester) async {
    final container = await _pumpRail(tester);

    container.read(selectedPlayerProvider.notifier).select(player());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(container.read(selectedPlayerProvider), isNull);
    expect(find.text('Pick a player to see their card here'), findsOneWidget);
  });

  test('tapping the open row again closes the panel', () {
    final container = ProviderContainer();

    addTearDown(container.dispose);

    final notifier = container.read(selectedPlayerProvider.notifier);
    final subject = player();

    notifier.toggle(subject);

    expect(container.read(selectedPlayerProvider)?.id, subject.id);

    notifier.toggle(subject);

    expect(container.read(selectedPlayerProvider), isNull);
  });

  test('tapping a different row moves the panel rather than closing it', () {
    final container = ProviderContainer();

    addTearDown(container.dispose);

    final notifier = container.read(selectedPlayerProvider.notifier);

    notifier.toggle(player());
    notifier.toggle(player(id: 2, nickname: 'other'));

    expect(container.read(selectedPlayerProvider)?.nickname, 'other');
  });
}
