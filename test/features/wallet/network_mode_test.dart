import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/wallet/application/network_mode_provider.dart';
import 'package:playchess2earn/src/features/wallet/data/mappers/network_mode_mapper.dart';
import 'package:playchess2earn/src/features/wallet/data/models/network_mode.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/network_mode.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/network_mode_repository.dart';

/// Whether this deployment's chains carry test money (EG-852), from
/// `GET /crypto/network`. Anything but a clear TESTNET or MAINNET reads as
/// off, so the real site never shows the test ribbon by mistake.
class _FakeRepository implements NetworkModeRepository {
  _FakeRepository(this._answer);

  final Future<WalletNetworkMode> Function() _answer;

  int calls = 0;

  @override
  Future<WalletNetworkMode> getMode() {
    calls++;

    return _answer();
  }
}

Future<WalletNetworkMode> _read(_FakeRepository repository) async {
  final container = ProviderContainer(
    overrides: [networkModeRepositoryProvider.overrideWithValue(repository)],
  );

  addTearDown(container.dispose);

  return container.read(walletNetworkModeProvider.future);
}

void main() {
  test('the wire modes read as their own, anything else as off', () {
    WalletNetworkMode fromJson(Map<String, dynamic> json) =>
        walletNetworkModeFromModel(NetworkModeModel.fromJson(json));

    expect(fromJson({'mode': 'TESTNET'}), WalletNetworkMode.testnet);
    expect(fromJson({'mode': 'MAINNET'}), WalletNetworkMode.mainnet);
    expect(fromJson({'mode': 'OFF'}), WalletNetworkMode.off);
    expect(fromJson({'mode': 'REGTEST'}), WalletNetworkMode.off);
    expect(fromJson(<String, dynamic>{}), WalletNetworkMode.off);
  });

  test('a testnet deployment reads as testnet', () async {
    final mode = await _read(_FakeRepository(() async => .testnet));

    expect(mode, WalletNetworkMode.testnet);
  });

  test('a mainnet deployment reads as mainnet', () async {
    final mode = await _read(_FakeRepository(() async => .mainnet));

    expect(mode, WalletNetworkMode.mainnet);
  });

  test('an older server without the endpoint reads as off', () async {
    final notFound = DioException(
      requestOptions: RequestOptions(path: '/crypto/network'),
      response: Response(
        requestOptions: RequestOptions(path: '/crypto/network'),
        statusCode: 404,
      ),
      type: .badResponse,
    );

    final mode = await _read(_FakeRepository(() => Future.error(notFound)));

    expect(mode, WalletNetworkMode.off);
  });

  test('an unreachable server reads as off', () async {
    final down = DioException(
      requestOptions: RequestOptions(path: '/crypto/network'),
      type: .connectionError,
    );

    final mode = await _read(_FakeRepository(() => Future.error(down)));

    expect(mode, WalletNetworkMode.off);
  });

  test('the mode is asked once per session', () async {
    final repository = _FakeRepository(() async => .testnet);
    final container = ProviderContainer(
      overrides: [networkModeRepositoryProvider.overrideWithValue(repository)],
    );

    addTearDown(container.dispose);

    await container.read(walletNetworkModeProvider.future);
    await container.read(walletNetworkModeProvider.future);

    expect(repository.calls, 1);
  });
}
