import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/presentation/responsible_play_view.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_excluded_panel.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_exclusion_card.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_limits_card.dart';
import 'package:playchess2earn/src/features/responsible/presentation/widgets/rg_timeout_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'responsible_fakes.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

Future<void> _pump(
  WidgetTester tester,
  FakeResponsibleRepository repository, {
  Size surface = const Size(900, 3000),
}) async {
  tester.view.physicalSize = surface;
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

ResponsibleState _withBreak(ResponsibleBreak activeBreak) =>
    FakeResponsibleRepository.defaultState().copyWith(activeBreak: activeBreak);

void main() {
  testWidgets('an untouched account gets all five cards and no banner', (
    tester,
  ) async {
    await _pump(tester, FakeResponsibleRepository());

    expect(find.byType(RgLimitsCard), findsOneWidget);
    expect(find.byType(RgExclusionCard), findsOneWidget);
    expect(find.byType(RgTimeoutBanner), findsNothing);
    expect(find.byType(RgExcludedPanel), findsNothing);
  });

  testWidgets('a self-excluded player sees the takeover instead of the cards', (
    tester,
  ) async {
    final repository = FakeResponsibleRepository(
      initial: _withBreak(
        ResponsibleBreak(
          kind: .selfExclusion,
          startedAt: DateTime(2026, 6, 13),
          endsAt: DateTime(2027, 6, 13),
          payoutState: .filed,
          payoutAmountUsd: 10,
        ),
      ),
    );

    await _pump(tester, repository);

    expect(find.byType(RgExcludedPanel), findsOneWidget);
    expect(find.byType(RgLimitsCard), findsNothing);
    expect(find.byType(RgExclusionCard), findsNothing);
  });

  testWidgets('a returned balance names the amount that is on its way', (
    tester,
  ) async {
    final repository = FakeResponsibleRepository(
      initial: _withBreak(
        ResponsibleBreak(
          kind: .selfExclusion,
          startedAt: DateTime(2026, 6, 13),
          endsAt: DateTime(2027, 6, 13),
          payoutState: .filed,
          payoutAmountUsd: 10,
        ),
      ),
    );

    await _pump(tester, repository);

    expect(find.textContaining('Balance returned'), findsOneWidget);
    expect(find.textContaining(r'$10'), findsOneWidget);
  });

  testWidgets('with no payout destination the panel says held, not sent', (
    tester,
  ) async {
    final repository = FakeResponsibleRepository(
      initial: _withBreak(
        ResponsibleBreak(
          kind: .selfExclusion,
          startedAt: DateTime(2026, 6, 13),
          endsAt: DateTime(2027, 6, 13),
          payoutState: .noDestination,
          payoutAmountUsd: 10,
        ),
      ),
    );

    await _pump(tester, repository);

    expect(find.textContaining('Balance held'), findsOneWidget);
    expect(find.textContaining('Balance returned'), findsNothing);
  });

  testWidgets('a timeout adds the banner and leaves every card editable', (
    tester,
  ) async {
    final repository = FakeResponsibleRepository(
      initial: _withBreak(
        ResponsibleBreak(
          kind: .timeout,
          startedAt: DateTime.now(),
          endsAt: DateTime.now().add(const Duration(days: 6)),
        ),
      ),
    );

    await _pump(tester, repository);

    expect(find.byType(RgTimeoutBanner), findsOneWidget);
    // Pinned: during a timeout the one thing still allowed is making the pause
    // longer, so the cards must stay live.
    expect(find.byType(RgLimitsCard), findsOneWidget);
    expect(find.byType(RgTimeoutCard), findsOneWidget);
    expect(find.byType(RgExcludedPanel), findsNothing);
  });

  testWidgets('an enforced loss limit says nothing about being advisory', (
    tester,
  ) async {
    await _pump(tester, FakeResponsibleRepository());

    expect(find.textContaining('not being enforced'), findsNothing);
  });

  testWidgets('a loss limit that cannot fire says so rather than pretend', (
    tester,
  ) async {
    final repository = FakeResponsibleRepository(
      initial: FakeResponsibleRepository.defaultState().copyWith(
        isLossLimitAdvisory: true,
      ),
    );

    await _pump(tester, repository);

    expect(find.textContaining('not being enforced'), findsOneWidget);
  });
}
