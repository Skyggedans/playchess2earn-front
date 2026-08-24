import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/create_game_form.dart';
import 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';
import 'package:playchess2earn/src/features/responsible/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import 'responsible_fakes.dart';

const _viewer = User(id: 1, email: 'bob@test', nickname: 'bob');

ResponsibleState _withBreak(ResponsibleBreak activeBreak) =>
    FakeResponsibleRepository.defaultState().copyWith(activeBreak: activeBreak);

/// A timeout AND a spent loss limit at once — the case that decides which
/// takeover outranks the other.
ResponsibleState _withBreakAndSpentLossLimit(ResponsibleBreak activeBreak) {
  final base = _withBreak(activeBreak);

  return base.copyWith(
    limits: base.limits
        .map(
          (limit) => limit.field == ResponsibleLimitField.lossDaily
              ? limit.copyWith(capUsd: 50, usedUsd: 50)
              : limit,
        )
        .toList(),
  );
}

Future<void> _pumpForm(WidgetTester tester, ResponsibleState state) async {
  tester.view.physicalSize = const Size(700, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        // A signed-in viewer: `ResponsibleNotifier` short-circuits to an empty
        // state for anonymous ones, so a null user would test nothing.
        currentUserProvider.overrideWith((ref) async => _viewer),
        responsibleRepositoryProvider.overrideWith(
          (ref) => FakeResponsibleRepository(initial: state),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: CreateGameForm(balance: 500, onAddFunds: (_) {}),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Future<void> _pumpTakeover(
  WidgetTester tester, {
  required ResponsibleBreakKind kind,
  DateTime? endsAt,
}) async {
  await tester.binding.setSurfaceSize(const Size(900, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 460,
            child: RgBreakTakeover(
              kind: kind,
              endsAt: endsAt,
              onReviewBreak: () {},
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a timeout names when it lifts', (tester) async {
    await _pumpTakeover(
      tester,
      kind: .timeout,
      endsAt: DateTime.now().add(const Duration(hours: 5)),
    );

    expect(find.text('Your timeout is running'), findsOneWidget);
    expect(find.textContaining('It ends in'), findsOneWidget);
  });

  // A self-exclusion with no end date never lifts on its own, and "ends in —"
  // would promise the opposite of what it is.
  testWidgets('a permanent self-exclusion promises no end date', (
    tester,
  ) async {
    await _pumpTakeover(tester, kind: .selfExclusion);

    expect(
      find.text('The money side of this account is closed'),
      findsOneWidget,
    );
    expect(
      find.text('It stays closed until you ask us to reopen it.'),
      findsOneWidget,
    );
    expect(find.textContaining('It ends in'), findsNothing);
  });

  testWidgets('a dated self-exclusion names the date it reopens', (
    tester,
  ) async {
    await _pumpTakeover(
      tester,
      kind: .selfExclusion,
      endsAt: DateTime(2027, 3, 14),
    );

    expect(find.textContaining('It reopens on'), findsOneWidget);
  });

  testWidgets('a break replaces the create-game form, stake field and all', (
    tester,
  ) async {
    await _pumpForm(
      tester,
      _withBreak(
        ResponsibleBreak(
          kind: .timeout,
          startedAt: DateTime.now(),
          endsAt: DateTime.now().add(const Duration(days: 2)),
        ),
      ),
    );

    expect(find.byType(RgBreakTakeover), findsOneWidget);
    expect(find.byType(BalanceAndStakeSection), findsNothing);
    expect(find.byType(StartGameSection), findsNothing);
  });

  // A limit pauses one window; a break closes the money side outright. Drawing
  // "you're down $50 this period" over a self-exclusion names the wrong reason.
  testWidgets('a break outranks a loss limit that is also spent', (
    tester,
  ) async {
    await _pumpForm(
      tester,
      _withBreakAndSpentLossLimit(
        ResponsibleBreak(kind: .selfExclusion, startedAt: DateTime.now()),
      ),
    );

    expect(find.byType(RgBreakTakeover), findsOneWidget);
    expect(find.byType(RgLossTakeover), findsNothing);
  });

  testWidgets('no break leaves the form exactly as it was', (tester) async {
    await _pumpForm(tester, FakeResponsibleRepository.defaultState());

    expect(find.byType(RgBreakTakeover), findsNothing);
    expect(find.byType(BalanceAndStakeSection), findsOneWidget);
  });
}
