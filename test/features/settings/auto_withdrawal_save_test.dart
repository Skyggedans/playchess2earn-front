import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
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

// The same wallet, whitelisted under both tokens: two distinct rows in
// `availableAddresses` that share every field except [token]. This is the
// shape that collapses into one indistinguishable entry if the picker is
// keyed by address string instead of the full (network, token, address)
// triple.
const _sharedUsdt = WalletPayoutAddress(
  network: .eth,
  token: .usdt,
  address: '0xshared',
);

const _sharedUsdc = WalletPayoutAddress(
  network: .eth,
  token: .usdc,
  address: '0xshared',
);

// Both chains the fixtures below ever pick a destination on, each with its
// own flat fee — `_AutoWithdraw` reads the fee for whichever network the
// current destination sits on, never a single hardcoded figure.
const _networks = [
  WalletNetworkInfo(
    network: .eth,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 3,
    withdrawalFeeUsd: 1,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: '',
  ),
  WalletNetworkInfo(
    network: .trx,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 1,
    withdrawalFeeUsd: 0.5,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: '',
  ),
];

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
        walletNetworksProvider.overrideWith((ref) async => _networks),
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

/// Like [_pump], but built on an externally-held [ProviderContainer] instead
/// of a plain [ProviderScope] — the only way to change what
/// `walletAutoWithdrawalProvider` returns and force a genuine refetch mid-test,
/// rather than asserting against one static fixture for the widget's whole
/// life. [current] is read fresh by the provider override on every
/// invalidation, so mutating it and then calling
/// `container.invalidate(walletAutoWithdrawalProvider)` simulates the server
/// answering differently on the next poll.
Future<({ProviderContainer container, _RecordingAutoWithdrawalRepository repo})>
_pumpRefetchable(
  WidgetTester tester,
  WalletAutoWithdrawal Function() current,
) async {
  final repo = _RecordingAutoWithdrawalRepository();

  final container = ProviderContainer(
    overrides: [
      walletAutoWithdrawalProvider.overrideWith((ref) async => current()),
      walletNetworksProvider.overrideWith((ref) async => _networks),
      saveWalletAutoWithdrawalUseCaseProvider.overrideWith(
        (ref) => SaveWalletAutoWithdrawalUseCase(repository: repo),
      ),
    ],
  );

  addTearDown(container.dispose);

  await tester.binding.setSurfaceSize(const Size(900, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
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

  return (container: container, repo: repo);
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

    await tester.tap(find.byType(SettingsSelect<WalletPayoutAddress>));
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

  testWidgets('a failed disable leaves the switch reading on, not off', (
    tester,
  ) async {
    // CRITICAL: isOn.value used to commit before the PUT and never roll back.
    // A player switching off, the request failing, and the switch settling on
    // OFF while the server still holds the instruction is the one state where
    // being wrong costs the most — the scheduler keeps paying out with
    // nothing on screen to say so.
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

    repo.failNext = Exception('network down');

    await tester.tap(find.byType(SettingsToggle).first);
    await tester.pumpAndSettle();

    final toggle = tester.widget<SettingsToggle>(
      find.byType(SettingsToggle).first,
    );

    expect(toggle.isOn, isTrue);
    expect(find.text("Couldn't save auto-withdraw"), findsOneWidget);
  });

  testWidgets(
    'a failed destination change leaves the original destination selected',
    (tester) async {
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

      repo.failNext = Exception('network down');

      await tester.tap(find.byType(SettingsSelect<WalletPayoutAddress>));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('0xbbb2'));
      await tester.pumpAndSettle();

      final select = tester.widget<SettingsSelect<WalletPayoutAddress>>(
        find.byType(SettingsSelect<WalletPayoutAddress>),
      );

      expect(select.selected, _addressA);
      expect(find.text("Couldn't save auto-withdraw"), findsOneWidget);
    },
  );

  testWidgets('a failed threshold save reverts the field to the stored value', (
    tester,
  ) async {
    final repo = await _pump(
      tester,
      const WalletAutoWithdrawal(
        isEnabled: true,
        minThresholdUsd: 5,
        availableAddresses: [_addressA],
        thresholdUsd: 80,
        network: .eth,
        token: .usdt,
        toAddress: '0xaaa1',
      ),
    );

    repo.failNext = Exception('network down');

    await tester.enterText(find.byType(TextField), '999');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(find.byType(TextField));

    expect(field.controller!.text, '80.00');
    expect(find.text("Couldn't save auto-withdraw"), findsOneWidget);
  });

  testWidgets(
    'the same wallet whitelisted under two tokens sends the one actually '
    'picked',
    (tester) async {
      // Three lenses independently flagged this: a picker keyed by address
      // string alone collapses two rows sharing an address into one, so
      // choosing the second silently saves the first's token — a withdrawal
      // filed in the wrong asset from a screen that showed the right one.
      final repo = await _pump(
        tester,
        const WalletAutoWithdrawal(
          isEnabled: true,
          minThresholdUsd: 5,
          availableAddresses: [_sharedUsdt, _sharedUsdc],
          thresholdUsd: 77,
          network: .eth,
          token: .usdt,
          toAddress: '0xshared',
        ),
      );

      await tester.tap(find.byType(SettingsSelect<WalletPayoutAddress>));
      await tester.pumpAndSettle();

      await tester.tap(find.textContaining('USDC'));
      await tester.pumpAndSettle();

      expect(repo.calls, hasLength(1));

      final call = repo.calls.single;

      expect(call.network, WalletNetwork.eth);
      expect(call.token, WalletToken.usdc);
      expect(call.toAddress, '0xshared');
    },
  );

  testWidgets(
    'a live instruction whose destination is no longer offered can still be '
    'turned off',
    (tester) async {
      // The network behind the stored destination was disabled in config:
      // availableAddresses comes back empty even though the instruction is
      // still enabled server-side. Reading that as "never withdrawn" would
      // show a false explanation and null out onChanged — making a live,
      // paying instruction impossible to stop.
      final repo = await _pump(
        tester,
        const WalletAutoWithdrawal(
          isEnabled: true,
          minThresholdUsd: 5,
          availableAddresses: [],
          thresholdUsd: 80,
          network: .eth,
          token: .usdt,
          toAddress: '0xold',
        ),
      );

      final toggle = tester.widget<SettingsToggle>(
        find.byType(SettingsToggle).first,
      );

      expect(toggle.isOn, isTrue);
      expect(toggle.onChanged, isNotNull);
      expect(find.textContaining("isn't accepted right now"), findsOneWidget);
      expect(find.textContaining('first completed withdrawal'), findsNothing);
      // The switch reads ON, which any player takes as "this is running" —
      // it is not: the scheduler still lists the instruction, but every tick
      // throws on the disabled network and is swallowed. This is the one
      // clause that says so.
      expect(find.textContaining('Nothing is being paid out'), findsOneWidget);

      await tester.tap(find.byType(SettingsToggle).first);
      await tester.pumpAndSettle();

      expect(repo.calls, hasLength(1));

      final call = repo.calls.single;

      expect(call.isEnabled, isFalse);
      expect(call.network, WalletNetwork.eth);
      expect(call.token, WalletToken.usdt);
      expect(call.toAddress, '0xold');
    },
  );

  testWidgets(
    'once already off, the destination-gone message drops the dead "turn it '
    'off" clause',
    (tester) async {
      // The message used to render unconditionally whenever availableAddresses
      // was empty and toAddress was set — including after the player follows
      // its own advice and turns the switch off, at which point canToggle goes
      // false and "you can still turn auto-withdraw off here" points at a
      // control that no longer responds. The "nothing is being paid out"
      // reassurance is moot here too: the switch already reads off.
      await _pump(
        tester,
        const WalletAutoWithdrawal(
          isEnabled: false,
          minThresholdUsd: 5,
          availableAddresses: [],
          thresholdUsd: 80,
          network: .eth,
          token: .usdt,
          toAddress: '0xold',
        ),
      );

      final toggle = tester.widget<SettingsToggle>(
        find.byType(SettingsToggle).first,
      );

      expect(toggle.isOn, isFalse);
      expect(toggle.onChanged, isNull);
      expect(find.textContaining("isn't accepted right now"), findsOneWidget);
      expect(find.textContaining('Nothing is being paid out'), findsNothing);
      expect(find.textContaining('turn auto-withdraw off here'), findsNothing);
    },
  );

  testWidgets(
    'a stored destination missing from the whitelist is sent unchanged on '
    'disable, never silently swapped for another address',
    (tester) async {
      // The old code read `_config.toAddress` straight into local state and
      // resolved it with `addresses.firstWhere` outside any try — a stored
      // address absent from a *non-empty* whitelist threw, unhandled, and
      // every interaction became a silent no-op. The fix that removed that
      // crash went too far the other way: it fed the same fallback
      // (`addresses.first`, here B) into every save, so a player who only
      // meant to edit the threshold — or turn a live A-instruction off —
      // silently redirected their payout to B, an address they never chose.
      // A's the one on file; it must be the one sent, unconditionally.
      final repo = await _pump(
        tester,
        const WalletAutoWithdrawal(
          isEnabled: true,
          minThresholdUsd: 5,
          availableAddresses: [_addressB],
          thresholdUsd: 77,
          network: .eth,
          token: .usdt,
          toAddress: '0xstale',
        ),
      );

      await tester.tap(find.byType(SettingsToggle).first);
      await tester.pumpAndSettle();

      expect(repo.calls, hasLength(1));

      final call = repo.calls.single;

      expect(call.isEnabled, isFalse);
      expect(call.network, WalletNetwork.eth);
      expect(call.token, WalletToken.usdt);
      expect(call.toAddress, '0xstale');
    },
  );

  testWidgets(
    'a stored destination missing from the whitelist is never shown as if a '
    'different one were selected',
    (tester) async {
      // The visual half of the same bug: the picker's `selected` value came
      // from the same substituted fallback as the save did, so the screen
      // showed B highlighted as "the" destination while the server actually
      // held A. Nothing on screen said A was the real one, or that B had
      // never been chosen. The picker must show no selection here, and the
      // saved (unselectable) address must still be named.
      await _pump(
        tester,
        const WalletAutoWithdrawal(
          isEnabled: true,
          minThresholdUsd: 5,
          availableAddresses: [_addressB],
          thresholdUsd: 77,
          network: .eth,
          token: .usdt,
          toAddress: '0xstale',
        ),
      );

      final select = tester.widget<SettingsSelect<WalletPayoutAddress>>(
        find.byType(SettingsSelect<WalletPayoutAddress>),
      );

      expect(select.selected, isNull);
      expect(select.hintText, contains('0xstale'));
      expect(find.textContaining("isn't accepted right now"), findsOneWidget);
    },
  );

  testWidgets('picking a new destination while off, then turning on, sends the '
      'picked address — not the stale one on file', (tester) async {
    // The bug this closes: the picker used to render only while
    // isOn.value was true, so a player stuck off because their stored
    // destination fell off the whitelist had no way to choose a
    // different one — toggle(true) kept resending the same address the
    // server had already refused, with no path back on.
    final repo = await _pump(
      tester,
      const WalletAutoWithdrawal(
        isEnabled: false,
        minThresholdUsd: 5,
        availableAddresses: [_addressB],
        thresholdUsd: 77,
        network: .eth,
        token: .usdt,
        toAddress: '0xstale',
      ),
    );

    await tester.tap(find.byType(SettingsSelect<WalletPayoutAddress>));
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('0xbbb2'));
    await tester.pumpAndSettle();

    // Picking while off stages the choice locally — there is no live
    // instruction yet for a save to update, so this alone sends nothing.
    expect(repo.calls, isEmpty);

    await tester.tap(find.byType(SettingsToggle).first);
    await tester.pumpAndSettle();

    expect(repo.calls, hasLength(1));

    final call = repo.calls.single;

    expect(call.isEnabled, isTrue);
    expect(call.network, WalletNetwork.trx);
    expect(call.token, WalletToken.usdc);
    expect(call.toAddress, '0xbbb2');
  });

  testWidgets(
    'turning off still sends the stored destination unchanged, now that the '
    'picker is visible while off too',
    (tester) async {
      // Broadening the picker's visibility to the off state must not touch
      // what disable sends: it still has to be exactly the address on file,
      // never something the picker's new off-state rendering resolved.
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

      await tester.tap(find.byType(SettingsToggle).first);
      await tester.pumpAndSettle();

      expect(repo.calls, hasLength(1));

      final call = repo.calls.single;

      expect(call.isEnabled, isFalse);
      expect(call.network, WalletNetwork.eth);
      expect(call.token, WalletToken.usdt);
      expect(call.toAddress, '0xaaa1');
    },
  );

  testWidgets('an invalid threshold is refused locally, never sent', (
    tester,
  ) async {
    final repo = await _pump(
      tester,
      const WalletAutoWithdrawal(
        isEnabled: true,
        minThresholdUsd: 5,
        availableAddresses: [_addressA],
        thresholdUsd: 80,
        network: .eth,
        token: .usdt,
        toAddress: '0xaaa1',
      ),
    );

    await tester.enterText(find.byType(TextField), '1');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(repo.calls, isEmpty);

    final belowMinimumHint = tester.widget<Text>(
      find.textContaining('Minimum threshold is'),
    );

    expect(belowMinimumHint.style?.color, Palette.red);

    // Letters never reach the field since EG-713; a lone decimal point is
    // what still gets there without being a number.
    await tester.enterText(find.byType(TextField), '.');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(repo.calls, isEmpty);

    // Refusing is right either way, but "Minimum threshold is $5.00" is the
    // wrong reason for text that never parsed as a number at all — it names a
    // number that was never in question.
    expect(find.textContaining('Minimum threshold is'), findsNothing);

    final unparseableHint = tester.widget<Text>(
      find.textContaining('threshold as a number'),
    );

    expect(unparseableHint.style?.color, Palette.red);
  });

  testWidgets(
    'the description shows the stored threshold, not what is being typed, '
    'and keeps cents',
    (tester) async {
      await _pump(
        tester,
        const WalletAutoWithdrawal(
          isEnabled: true,
          minThresholdUsd: 5,
          availableAddresses: [_addressA],
          thresholdUsd: 99.5,
          network: .eth,
          token: .usdt,
          toAddress: '0xaaa1',
        ),
      );

      // Seeded with cents preserved — not rounded to '100' or '99'.
      expect(find.text('99.50'), findsOneWidget);
      expect(find.textContaining('above \$99.50'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '250');
      await tester.pump();

      // Typed but never submitted: the description must not have moved.
      expect(find.textContaining('above \$99.50'), findsOneWidget);
      expect(find.textContaining('above \$250'), findsNothing);
    },
  );

  testWidgets(
    'the selected destination survives a refetch that reorders the list',
    (tester) async {
      // CryptoWithdrawalRepository.findAllByUserIdAndStatus has no ORDER BY —
      // the server makes no promise the row order stays put across a refetch.
      var current = const WalletAutoWithdrawal(
        isEnabled: true,
        minThresholdUsd: 5,
        availableAddresses: [_addressA, _addressB],
        thresholdUsd: 77,
        network: .eth,
        token: .usdt,
        toAddress: '0xaaa1',
      );

      final pumped = await _pumpRefetchable(tester, () => current);

      await tester.tap(find.byType(SettingsSelect<WalletPayoutAddress>));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('0xbbb2'));
      await tester.pumpAndSettle();

      expect(pumped.repo.calls.single.toAddress, '0xbbb2');

      // Same two rows, reversed order — what a reorder-blind refetch looks
      // like from the client's side.
      current = current.copyWith(
        availableAddresses: const [_addressB, _addressA],
      );
      pumped.container.invalidate(walletAutoWithdrawalProvider);
      await tester.pumpAndSettle();

      // A further save must still target B. A stale index cached from before
      // the reorder would now point at A instead — B's old position (1) is A's
      // new one.
      await tester.tap(find.byType(SettingsToggle).first);
      await tester.pumpAndSettle();

      final call = pumped.repo.calls.last;

      expect(call.network, WalletNetwork.trx);
      expect(call.token, WalletToken.usdc);
      expect(call.toAddress, '0xbbb2');
    },
  );

  testWidgets(
    'the selected destination is re-resolved, not indexed, after the list '
    'shortens',
    (tester) async {
      var current = const WalletAutoWithdrawal(
        isEnabled: true,
        minThresholdUsd: 5,
        availableAddresses: [_addressA, _addressB],
        thresholdUsd: 77,
        network: .trx,
        token: .usdc,
        toAddress: '0xbbb2', // B, sitting at index 1.
      );

      final pumped = await _pumpRefetchable(tester, () => current);

      // A's network was disabled: the list shortens to just B, now at index 0
      // instead of 1.
      current = current.copyWith(availableAddresses: const [_addressB]);
      pumped.container.invalidate(walletAutoWithdrawalProvider);
      await tester.pumpAndSettle();

      // A position cached from before the refetch (1) read against this
      // one-element list is exactly the RangeError finding 4 was written to
      // remove — this tap must save, not throw.
      await tester.tap(find.byType(SettingsToggle).first);
      await tester.pumpAndSettle();

      expect(pumped.repo.calls, hasLength(1));

      final call = pumped.repo.calls.single;

      expect(call.network, WalletNetwork.trx);
      expect(call.token, WalletToken.usdc);
      expect(call.toAddress, '0xbbb2');
    },
  );
}
