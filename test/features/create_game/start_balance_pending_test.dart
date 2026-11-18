import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

/// EG-772: the home form read a balance still on its way as zero, so every
/// staked game was "Need ◎10 more · Add funds" until the wallet answered — the
/// same fault EG-771 fixed in the challenge dialog.
Future<void> _pump(
  WidgetTester tester, {
  required num bet,
  required double? balance,
  VoidCallback? onRetryBalance,
  ValueChanged<double?>? onAddFunds,
}) async {
  await tester.binding.setSurfaceSize(const Size(900, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 7, nickname: 'winged004'),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 460,
              child: StartGameSection(
                game: Game.defaults().copyWith(
                  bet: Money.fromNum(bet, isoCode: 'USDT'),
                ),
                balance: balance,
                onRetryBalance: onRetryBalance,
                onAddFunds: onAddFunds ?? (_) {},
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

/// The spinner a busy Start turns in place of its label.
final _startSpinner = find.descendant(
  of: find.byType(GoldButton),
  matching: find.byType(CircularProgressIndicator),
);

/// Whether the kit button of type [T] would take a tap.
bool _isLive<T extends Widget>(WidgetTester tester) {
  final detector = find.descendant(
    of: find.byType(T),
    matching: find.byType(GestureDetector),
  );

  return tester.widget<GestureDetector>(detector.first).onTap != null;
}

void main() {
  final cg = t.home.cg;

  testWidgets(
    'a staked game whose balance is still on its way waits on a small spinner, '
    'not a shortfall',
    (tester) async {
      await _pump(tester, bet: 10, balance: null);

      expect(find.textContaining(cg.needPrefix), findsNothing);
      expect(find.byType(BlueButton), findsNothing);

      expect(_startSpinner, findsOneWidget);

      final size = tester.getSize(_startSpinner);

      expect(size.width, size.height);
      expect(size.width, lessThanOrEqualTo(24));
      expect(_isLive<GoldButton>(tester), isFalse);
      expect(_isLive<GhostButton>(tester), isFalse);
    },
  );

  testWidgets('a free game never waits on the balance', (tester) async {
    await _pump(tester, bet: 0, balance: null);

    expect(_startSpinner, findsNothing);
    expect(_isLive<GoldButton>(tester), isTrue);
    expect(_isLive<GhostButton>(tester), isTrue);
  });

  testWidgets(
    'a balance that could not be read says so with Try again and judges no '
    'shortfall',
    (tester) async {
      var retries = 0;

      await _pump(
        tester,
        bet: 10,
        balance: null,
        onRetryBalance: () {
          retries++;
        },
      );

      expect(find.text(cg.balanceFailed), findsOneWidget);
      expect(find.textContaining(cg.needPrefix), findsNothing);
      expect(_startSpinner, findsNothing);
      expect(_isLive<GoldButton>(tester), isFalse);

      await tester.tap(find.text(cg.balanceRetry));
      await tester.pump();

      expect(retries, 1);
    },
  );

  testWidgets('a known balance that covers the stake frees Start', (
    tester,
  ) async {
    await _pump(tester, bet: 10, balance: 500);

    expect(_startSpinner, findsNothing);
    expect(_isLive<GoldButton>(tester), isTrue);
  });

  testWidgets(
    'the shortfall CTA names the amount it adds and pre-fills the deposit '
    'with it',
    (tester) async {
      double? prefilled;

      await _pump(
        tester,
        bet: 10,
        balance: 4,
        onAddFunds: (amount) => prefilled = amount,
      );

      final cta = find.descendant(
        of: find.byType(BlueButton),
        matching: find.textContaining(
          '6 ${cg.addAndPlaySuffix}',
          findRichText: true,
        ),
      );

      expect(cta, findsOneWidget);
      expect(find.text(t.lobby.balanceCard.addFunds), findsNothing);

      await tester.tap(find.byType(BlueButton));

      expect(prefilled, 6);
    },
  );
}
