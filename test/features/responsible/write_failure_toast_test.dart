import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_play_view.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'responsible_fakes.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

Future<void> _pump(
  WidgetTester tester,
  FakeResponsibleRepository repository,
) async {
  tester.view.physicalSize = const Size(900, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
        responsibleRepositoryProvider.overrideWith((ref) => repository),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: ResponsiblePlayView()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a reality-check interval the server refuses says so', (
    tester,
  ) async {
    // setRealityCheckMinutes returns whether the write landed, and the view
    // used to hand it straight to the widget as a tear-off — throwing the
    // answer away. A refused write left the old interval on screen with the
    // new one selected and nothing said.
    final repository = FakeResponsibleRepository();

    await _pump(tester, repository);

    repository.failNext = Exception('offline');

    await tester.tap(find.text('30 min'));
    await tester.pumpAndSettle();

    expect(repository.realityCheckCalls, [30]);
    expect(
      find.text("That didn't go through. Your limits haven't changed."),
      findsOneWidget,
    );
  });

  testWidgets('an interval the server takes stays quiet about failure', (
    tester,
  ) async {
    final repository = FakeResponsibleRepository();

    await _pump(tester, repository);

    await tester.tap(find.text('30 min'));
    await tester.pumpAndSettle();

    expect(repository.realityCheckCalls, [30]);
    expect(
      find.text("That didn't go through. Your limits haven't changed."),
      findsNothing,
    );
  });
}
