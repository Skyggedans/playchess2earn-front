import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/application/providers.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/create_game_form.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

Money _usdt(num amount) => Money.fromNum(amount, isoCode: 'USDT');

/// The form in an ordinary region, where the stake is the creator's to type.
/// Returns the container the draft lives in.
Future<ProviderContainer> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(700, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        isRealMoneyAllowedProvider.overrideWithValue(true),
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

  await tester.pump(const Duration(milliseconds: 100));

  return ProviderScope.containerOf(tester.element(find.byType(CreateGameForm)));
}

/// Taps [option] in the fair-play section.
Future<void> _choose(WidgetTester tester, String option) async {
  final finder = find.descendant(
    of: find.byType(FairPlaySection),
    matching: find.text(option),
  );

  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
}

/// Leaves [text] in the stake field, which reports the amount on every edit
/// and zero for a field left empty.
Future<void> _typeStake(WidgetTester tester, String text) async {
  final field = find.descendant(
    of: find.byType(BalanceAndStakeSection),
    matching: find.byType(TextField),
  );

  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pump();
}

/// The stake field writes zero the moment it is erased, so an amount typed
/// again from scratch crosses zero twice. The default may follow the stake
/// only until the creator taps Off or Full; after that the choice is theirs,
/// whatever the stake does.
void main() {
  final cg = t.home.cg;

  testWidgets(
    'an Off chosen at a stake survives the stake erased and typed again',
    (tester) async {
      final container = await _pump(tester);

      await _choose(tester, cg.fpOff);
      await _typeStake(tester, '');
      await _typeStake(tester, '20');

      final draft = container.read(newGameDraftProvider);

      expect(draft.bet, _usdt(20));
      expect(draft.recordable, isFalse);
      expect(find.textContaining(cg.fairPlayNote), findsNothing);
    },
  );

  testWidgets('a Full chosen on a free game survives a stake set and erased', (
    tester,
  ) async {
    final container = await _pump(tester);

    await _typeStake(tester, '0');
    await _choose(tester, cg.fpFull);
    await _typeStake(tester, '10');
    await _typeStake(tester, '');

    final draft = container.read(newGameDraftProvider);

    expect(draft.bet.isZero, isTrue);
    expect(draft.recordable, isTrue);
  });

  testWidgets('a reset draft follows the stake again', (tester) async {
    // A reset draft is nobody's choice yet, so the stake leads fair play from
    // there: erased it is Off, typed again it is Full.
    final container = await _pump(tester);

    await _choose(tester, cg.fpOff);
    container.read(newGameDraftProvider.notifier).reset();
    await tester.pump();
    await _typeStake(tester, '');

    expect(container.read(newGameDraftProvider).recordable, isFalse);

    await _typeStake(tester, '20');

    expect(container.read(newGameDraftProvider).recordable, isTrue);
  });

  test(
    "another game's terms keep their choice through a stake typed again",
    () {
      // "Find a new game" after an abort hands over a staked Off game; the
      // creator then erases its stake and types another one.
      final container = ProviderContainer(
        overrides: [isRealMoneyAllowedProvider.overrideWithValue(true)],
      );

      addTearDown(container.dispose);

      final draft = container.read(newGameDraftProvider.notifier);

      void stake(num amount) => draft.update(
        container.read(newGameDraftProvider).copyWith(bet: _usdt(amount)),
      );

      draft.replace(
        Game.defaults().copyWith(bet: _usdt(10), recordable: false),
      );
      stake(0);
      stake(20);

      expect(container.read(newGameDraftProvider).recordable, isFalse);
    },
  );
}
