import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_play_view.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_usage_bar.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'responsible_fakes.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

Future<void> _pump(
  WidgetTester tester,
  FakeResponsibleRepository repository,
) async {
  tester.view.physicalSize = const Size(900, 3600);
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

ResponsibleState _withLimit(ResponsibleLimit limit) {
  final base = FakeResponsibleRepository.defaultState();

  return base.copyWith(
    limits: base.limits
        .map((existing) => existing.field == limit.field ? limit : existing)
        .toList(),
  );
}

/// The colour the bar is actually painted, whatever the widget was told.
Color _barColour(WidgetTester tester) {
  final bar = tester.widget<LinearProgressIndicator>(
    find.descendant(
      of: find.byType(RgUsageBar).first,
      matching: find.byType(LinearProgressIndicator),
    ),
  );

  return bar.valueColor!.value!;
}

void main() {
  testWidgets('every limit starts at No limit, and draws no usage bar', (
    tester,
  ) async {
    await _pump(tester, FakeResponsibleRepository());

    expect(find.text('No limit'), findsWidgets);
    expect(find.byType(RgUsageBar), findsNothing);
  });

  testWidgets('a limit under way draws how much of it is gone', (tester) async {
    final repository = FakeResponsibleRepository(
      initial: _withLimit(
        const ResponsibleLimit(
          field: .depositDaily,
          capUsd: 500,
          usedUsd: 150,
          remainingUsd: 350,
          options: [100, 250, 500, 1000, 2500, null],
        ),
      ),
    );

    await _pump(tester, repository);

    expect(find.byType(RgUsageBar), findsOneWidget);
    expect(find.text(r'$150 of $500 used'), findsOneWidget);
    expect(_barColour(tester), Palette.yellow);
  });

  testWidgets('a usage bar past eighty-five per cent turns red', (
    tester,
  ) async {
    final repository = FakeResponsibleRepository(
      initial: _withLimit(
        const ResponsibleLimit(
          field: .depositDaily,
          capUsd: 500,
          usedUsd: 450,
          remainingUsd: 50,
          options: [100, 250, 500, 1000, 2500, null],
        ),
      ),
    );

    await _pump(tester, repository);

    // Red before the limit bites, not at it: a bar that only changes colour
    // once you are refused tells you nothing you cannot already see.
    expect(_barColour(tester), Palette.red);
  });

  testWidgets('a pending raise shows the target and when it lands', (
    tester,
  ) async {
    final repository = FakeResponsibleRepository(
      initial: _withLimit(
        ResponsibleLimit(
          field: .depositWeekly,
          capUsd: 1500,
          usedUsd: 420,
          options: const [250, 500, 1500, 2500, 5000, null],
          pending: ResponsiblePendingRaise(
            toUsd: 2500,
            effectiveAt: DateTime(2026, 6, 14, 14, 5),
          ),
        ),
      ),
    );

    await _pump(tester, repository);

    expect(find.textContaining(r'$2,500'), findsOneWidget);
    expect(find.textContaining('Jun 14'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('cancelling a pending raise asks the server exactly once', (
    tester,
  ) async {
    final repository = FakeResponsibleRepository(
      initial: _withLimit(
        ResponsibleLimit(
          field: .depositWeekly,
          capUsd: 1500,
          usedUsd: 420,
          options: const [250, 500, 1500, 2500, 5000, null],
          pending: ResponsiblePendingRaise(
            toUsd: 2500,
            effectiveAt: DateTime(2026, 6, 14, 14, 5),
          ),
        ),
      ),
    );

    await _pump(tester, repository);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(repository.cancelCalls, [ResponsibleLimitField.depositWeekly]);
    expect(find.text('Scheduled raise cancelled'), findsOneWidget);
  });

  testWidgets('picking a lower value saves at once, and says so', (
    tester,
  ) async {
    final repository = FakeResponsibleRepository(
      initial: _withLimit(
        const ResponsibleLimit(
          field: .depositDaily,
          capUsd: 500,
          usedUsd: 0,
          options: [100, 250, 500, 1000, 2500, null],
        ),
      ),
    );

    repository.nextState = _withLimit(
      const ResponsibleLimit(
        field: .depositDaily,
        capUsd: 250,
        usedUsd: 0,
        options: [100, 250, 500, 1000, 2500, null],
      ),
    );

    await _pump(tester, repository);
    await tester.tap(find.text(r'$500').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(r'$250').last);
    await tester.pumpAndSettle();

    expect(repository.limitCalls, [
      (field: ResponsibleLimitField.depositDaily, capUsd: 250.0),
    ]);
    expect(find.text(r'Limit lowered to $250 — in effect now'), findsOneWidget);
  });

  testWidgets('picking a higher value schedules it and says it waits a day', (
    tester,
  ) async {
    final repository = FakeResponsibleRepository(
      initial: _withLimit(
        const ResponsibleLimit(
          field: .depositDaily,
          capUsd: 500,
          usedUsd: 0,
          options: [100, 250, 500, 1000, 2500, null],
        ),
      ),
    );

    repository.nextState = _withLimit(
      ResponsibleLimit(
        field: .depositDaily,
        capUsd: 500,
        usedUsd: 0,
        options: const [100, 250, 500, 1000, 2500, null],
        pending: ResponsiblePendingRaise(
          toUsd: 1000,
          effectiveAt: DateTime.now().add(const Duration(hours: 24)),
        ),
      ),
    );

    await _pump(tester, repository);
    await tester.tap(find.text(r'$500').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(r'$1,000').last);
    await tester.pumpAndSettle();

    // The cap in force has not moved, and the screen says why.
    expect(find.text('Raise scheduled — takes effect in 24 h'), findsOneWidget);
  });

  testWidgets('a refused change says nothing changed', (tester) async {
    final repository = FakeResponsibleRepository(
      initial: _withLimit(
        const ResponsibleLimit(
          field: .depositDaily,
          capUsd: 500,
          usedUsd: 0,
          options: [100, 250, 500, 1000, 2500, null],
        ),
      ),
    );

    repository.failNext = Exception('nope');

    await _pump(tester, repository);
    await tester.tap(find.text(r'$500').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(r'$250').last);
    await tester.pumpAndSettle();

    expect(
      find.text("That didn't go through. Your limits haven't changed."),
      findsOneWidget,
    );
  });
}
