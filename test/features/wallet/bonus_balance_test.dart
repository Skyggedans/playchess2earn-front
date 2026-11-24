import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/wallet/application/bonus_provider.dart';
import 'package:playchess2earn/src/features/wallet/data/mappers/bonus_mapper.dart';
import 'package:playchess2earn/src/features/wallet/data/models/bonus.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/bonus.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/bonus_section.dart';

final _t = AppLocale.en.buildSync().wallet.bonuses;

final _expires = DateTime.utc(2026, 12, 24, 10);

/// `GET /bonuses` as the back answers it (EG-815): epoch milliseconds, amounts
/// as JSON numbers.
Map<String, dynamic> _answer() => {
  'heldUsd': 25.0,
  'grants': [
    {
      'id': 7,
      'amountUsd': 25.0,
      'wageringRequiredUsd': 125.0,
      'wageredUsd': 12.5,
      'status': 'ACTIVE',
      'source': 'PromotionPrize',
      'grantedAt': DateTime.utc(2026, 11, 24).millisecondsSinceEpoch,
      'convertedAt': null,
      'expiresAt': _expires.millisecondsSinceEpoch,
    },
    {
      'id': 3,
      'amountUsd': 1.0,
      'wageringRequiredUsd': 0.0,
      'wageredUsd': 0.0,
      'status': 'CONVERTED',
      'source': 'PromotionPrize',
      'grantedAt': DateTime.utc(2026, 11, 20).millisecondsSinceEpoch,
      'convertedAt': DateTime.utc(2026, 11, 20).millisecondsSinceEpoch,
      'expiresAt': null,
    },
    {
      'id': 2,
      'amountUsd': 2.0,
      'wageringRequiredUsd': 10.0,
      'wageredUsd': 4.0,
      'status': 'SOMETHING_NEW',
      'source': 'PromotionPrize',
      'grantedAt': null,
      'convertedAt': null,
      'expiresAt': null,
    },
  ],
};

Future<void> _pump(WidgetTester tester, BonusBalance? balance) async {
  await tester.binding.setSurfaceSize(const Size(900, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [bonusBalanceProvider.overrideWith((ref) async => balance)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: BonusSection()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  test('the bonus balance reads from the wire, unknown statuses kept', () {
    final balance = bonusBalanceModelToEntity(
      BonusBalanceModel.fromJson(_answer()),
    );

    expect(balance.heldUsd, 25);
    expect(balance.grants, hasLength(3));

    final first = balance.grants.first;

    expect(first.id, 7);
    expect(first.amountUsd, 25);
    expect(first.wageringRequiredUsd, 125);
    expect(first.wageredUsd, 12.5);
    expect(first.status, BonusGrantStatus.active);
    expect(first.expiresAt, _expires);
    expect(first.convertedAt, isNull);
    expect(balance.grants[1].status, BonusGrantStatus.converted);
    expect(balance.grants[2].status, BonusGrantStatus.unknown);
    expect(first.wageringProgress, closeTo(0.1, 1e-9));
    // Nothing to wager is all the way there, not a division by zero.
    expect(balance.grants[1].wageringProgress, 1);
  });

  testWidgets('each grant shows its amount, wagering, expiry and status', (
    tester,
  ) async {
    await _pump(
      tester,
      bonusBalanceModelToEntity(BonusBalanceModel.fromJson(_answer())),
    );

    expect(find.byKey(E2eKeys.walletBonuses), findsOneWidget);
    expect(find.text(_t.title), findsOneWidget);
    expect(find.text(_t.held(amount: r'$25.00')), findsOneWidget);
    expect(
      find.text(_t.wagered(done: r'$12.50', target: r'$125.00')),
      findsOneWidget,
    );
    expect(
      find.text(
        _t.expires(date: DateFormat.yMMMd('en').format(_expires.toLocal())),
      ),
      findsOneWidget,
    );
    expect(find.text(_t.status.active), findsOneWidget);
    expect(find.text(_t.status.converted), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsNWidgets(3));
  });

  testWidgets('no bonus answer, or no grants, draws nothing', (tester) async {
    await _pump(tester, null);

    expect(find.byKey(E2eKeys.walletBonuses), findsNothing);

    await _pump(tester, const BonusBalance(heldUsd: 0, grants: []));

    expect(find.byKey(E2eKeys.walletBonuses), findsNothing);
  });
}
