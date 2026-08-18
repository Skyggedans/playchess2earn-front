import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/payments_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_fields.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/wallet_repository.dart';
import 'package:playchess2earn/src/features/wallet/domain/usecases/save_wallet_auto_withdrawal_use_case.dart';

/// One call to `PUT /wallet/auto-withdrawal`, as the repository boundary
/// receives it.
typedef _SaveCall = ({
  bool isEnabled,
  double thresholdUsd,
  WalletNetwork network,
  WalletToken token,
  String toAddress,
});

/// Stubs only the repository boundary. `SaveWalletAutoWithdrawalUseCase` and
/// the real `WalletActions` notifier both still run — a miswiring in either
/// of those would show up in [calls] just as surely as one in the widget.
class _RecordingAutoWithdrawalRepository implements WalletRepository {
  final List<_SaveCall> calls = [];

  /// Set before a call to make that one call throw instead of recording.
  Object? failNext;

  @override
  Future<WalletAutoWithdrawal> saveAutoWithdrawal({
    required bool isEnabled,
    required double thresholdUsd,
    required WalletNetwork network,
    required WalletToken token,
    required String toAddress,
  }) async {
    final failure = failNext;

    if (failure != null) {
      failNext = null;
      throw failure;
    }

    calls.add((
      isEnabled: isEnabled,
      thresholdUsd: thresholdUsd,
      network: network,
      token: token,
      toAddress: toAddress,
    ));

    return WalletAutoWithdrawal(
      isEnabled: isEnabled,
      minThresholdUsd: 5,
      availableAddresses: const [],
      thresholdUsd: thresholdUsd,
      network: network,
      token: token,
      toAddress: toAddress,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError(invocation.memberName.toString());
}

const _addressA = WalletPayoutAddress(
  network: .eth,
  token: .usdt,
  address: '0xaaa1',
);

const _addressB = WalletPayoutAddress(
  network: .trx,
  token: .usdc,
  address: '0xbbb2',
);

Future<_RecordingAutoWithdrawalRepository> _pump(
  WidgetTester tester,
  WalletAutoWithdrawal config,
) async {
  final repo = _RecordingAutoWithdrawalRepository();

  await tester.binding.setSurfaceSize(const Size(900, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletAutoWithdrawalProvider.overrideWith((ref) async => config),
        saveWalletAutoWithdrawalUseCaseProvider.overrideWith(
          (ref) => SaveWalletAutoWithdrawalUseCase(repository: repo),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PaymentsSection(onOpenResponsiblePlay: () {}),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return repo;
}

void main() {
  testWidgets('turning it on sends the whole instruction', (tester) async {
    final repo = await _pump(
      tester,
      const WalletAutoWithdrawal(
        isEnabled: false,
        minThresholdUsd: 5,
        availableAddresses: [_addressA],
        thresholdUsd: 77,
        network: .eth,
        token: .usdt,
        toAddress: '0xaaa1',
      ),
    );

    await tester.tap(find.byType(SettingsToggle).first);
    await tester.pumpAndSettle();

    expect(repo.calls, hasLength(1));

    final call = repo.calls.single;

    expect(call.isEnabled, isTrue);
    expect(call.thresholdUsd, 77.0);
    expect(call.network, WalletNetwork.eth);
    expect(call.token, WalletToken.usdt);
    expect(call.toAddress, '0xaaa1');
  });

  testWidgets('turning it off sends isEnabled: false', (tester) async {
    final repo = await _pump(
      tester,
      const WalletAutoWithdrawal(
        isEnabled: true,
        minThresholdUsd: 5,
        availableAddresses: [_addressA],
        thresholdUsd: 77,
        network: .eth,
        token: .usdt,
        toAddress: '0xaaa1',
      ),
    );

    await tester.tap(find.byType(SettingsToggle).first);
    await tester.pumpAndSettle();

    expect(repo.calls, hasLength(1));
    expect(repo.calls.single.isEnabled, isFalse);
  });

  testWidgets('choosing a different destination sends that one', (
    tester,
  ) async {
    final repo = await _pump(
      tester,
      const WalletAutoWithdrawal(
        isEnabled: true,
        minThresholdUsd: 5,
        availableAddresses: [_addressA, _addressB],
        thresholdUsd: 77,
        network: .eth,
        token: .usdt,
        toAddress: '0xaaa1',
      ),
    );

    await tester.tap(find.byType(SettingsSelect<String>));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('0xbbb2'));
    await tester.pumpAndSettle();

    expect(repo.calls, hasLength(1));

    final call = repo.calls.single;

    expect(call.network, WalletNetwork.trx);
    expect(call.token, WalletToken.usdc);
    expect(call.toAddress, '0xbbb2');
  });

  testWidgets('the threshold is sent as typed, on commit', (tester) async {
    final repo = await _pump(
      tester,
      const WalletAutoWithdrawal(
        isEnabled: true,
        minThresholdUsd: 5,
        availableAddresses: [_addressA],
        thresholdUsd: 50,
        network: .eth,
        token: .usdt,
        toAddress: '0xaaa1',
      ),
    );

    await tester.enterText(find.byType(TextField), '250');
    await tester.pump();

    // Typing alone must not fire a PUT — one per keystroke would be a
    // withdrawal-instruction write on every digit.
    expect(repo.calls, isEmpty);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(repo.calls, hasLength(1));
    expect(repo.calls.single.thresholdUsd, 250.0);
  });

  testWidgets(
    'a failed save shows the error, and a later successful save clears it',
    (tester) async {
      final repo = await _pump(
        tester,
        const WalletAutoWithdrawal(
          isEnabled: true,
          minThresholdUsd: 5,
          availableAddresses: [_addressA],
          thresholdUsd: 50,
          network: .eth,
          token: .usdt,
          toAddress: '0xaaa1',
        ),
      );

      repo.failNext = Exception('save failed');

      await tester.enterText(find.byType(TextField), '60');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(find.text("Couldn't save auto-withdraw"), findsOneWidget);
      expect(repo.calls, isEmpty);

      await tester.enterText(find.byType(TextField), '70');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();

      expect(repo.calls, hasLength(1));
      expect(find.text("Couldn't save auto-withdraw"), findsNothing);
    },
  );
}
