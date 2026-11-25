import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/telegram/providers.dart';
import 'package:playchess2earn/src/features/geo/application/geo_provider.dart';
import 'package:playchess2earn/src/features/geo/domain/entities/geo_status.dart';

/// The one flag every money surface reads says no inside the Telegram Mini App
/// (EG-849), wherever the player is: the balance pill, the stake picker and
/// the paid tournament prize fund all hide on it.
ProviderContainer _container({required bool isTelegramMiniApp}) {
  final container = ProviderContainer(
    overrides: [
      isTelegramMiniAppProvider.overrideWithValue(isTelegramMiniApp),
      geoStatusProvider.overrideWith(
        (ref) async => const GeoStatus(
          decision: .allowed,
          countryCode: 'FR',
          countryName: 'France',
          freePlayAvailable: true,
        ),
      ),
    ],
  );

  addTearDown(container.dispose);

  return container;
}

void main() {
  test('inside Telegram real money is off even where it is allowed', () async {
    final container = _container(isTelegramMiniApp: true);

    await container.read(geoStatusProvider.future);

    expect(container.read(isRealMoneyAllowedProvider), isFalse);
  });

  test('outside Telegram the region decides, as before', () async {
    final container = _container(isTelegramMiniApp: false);

    await container.read(geoStatusProvider.future);

    expect(container.read(isRealMoneyAllowedProvider), isTrue);
  });
}
