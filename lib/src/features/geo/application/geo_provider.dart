import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/telegram/providers.dart';
import 'package:playchess2earn/src/features/geo/data/api/geo_api.dart';
import 'package:playchess2earn/src/features/geo/data/mappers/geo_mapper.dart';
import 'package:playchess2earn/src/features/geo/data/repositories/geo_repository_impl.dart';
import 'package:playchess2earn/src/features/geo/domain/entities/geo_status.dart';
import 'package:playchess2earn/src/features/geo/domain/repositories/geo_repository.dart';
import 'package:playchess2earn/src/features/geo/domain/usecases/get_geo_jurisdictions_use_case.dart';
import 'package:playchess2earn/src/features/geo/domain/usecases/get_geo_status_use_case.dart';
import 'package:playchess2earn/src/features/geo/domain/usecases/join_geo_waitlist_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'geo_provider.g.dart';

@riverpod
GeoRepository geoRepository(Ref ref) {
  // Unauthenticated: the wall is the first thing a blocked visitor sees, before
  // any account exists.
  return GeoRepositoryImpl(
    GeoApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
    const GeoMapper(),
  );
}

@riverpod
GetGeoStatusUseCase getGeoStatusUseCase(Ref ref) =>
    GetGeoStatusUseCase(geoRepository: ref.read(geoRepositoryProvider));

@riverpod
GetGeoJurisdictionsUseCase getGeoJurisdictionsUseCase(Ref ref) =>
    GetGeoJurisdictionsUseCase(geoRepository: ref.read(geoRepositoryProvider));

@riverpod
JoinGeoWaitlistUseCase joinGeoWaitlistUseCase(Ref ref) =>
    JoinGeoWaitlistUseCase(geoRepository: ref.read(geoRepositoryProvider));

/// Where the app believes this visitor is, and what that region may do.
///
/// Fetched lazily on the first watch — which is the gate's build, i.e. the first
/// route render. Deliberately not in `main()`: a network call there delays first
/// paint, and would have to be stubbed in every widget test.
///
/// `keepAlive` because a country does not change mid-session.
@Riverpod(keepAlive: true)
Future<GeoStatus> geoStatus(Ref ref) =>
    ref.read(getGeoStatusUseCaseProvider).call();

@riverpod
Future<GeoJurisdictions> geoJurisdictions(Ref ref) =>
    ref.read(getGeoJurisdictionsUseCaseProvider).call();

/// The single flag every money surface reads.
///
/// **Fails open.** `.value` makes both "still loading" and "the request
/// failed" read as allowed, so a slow or broken `/geo/status` can never hide the
/// product. Getting this backwards would take the whole app down on a backend
/// hiccup — the same trade the lock gate makes.
///
/// Off inside the Telegram Mini App, wherever the player is (EG-849): Telegram
/// sells digital goods for Stars alone, so the Mini App is free play only.
@Riverpod(keepAlive: true)
bool isRealMoneyAllowed(Ref ref) {
  if (ref.watch(isTelegramMiniAppProvider)) return false;

  return (ref.watch(geoStatusProvider).value?.decision ??
          GeoDecision.allowed) ==
      GeoDecision.allowed;
}

/// Whether the visitor has already dismissed the free-play notice.
///
/// Keyed by country so moving somewhere new shows it again. Persisted, because
/// the point of "Play for free" is that the wall stops interrupting afterwards.
@Riverpod(keepAlive: true)
class GeoNoticeAck extends _$GeoNoticeAck {
  @override
  Future<bool> build() async {
    final code = ref.watch(geoStatusProvider).value?.countryCode;

    if (code == null) return false;

    final preferences = await SharedPreferences.getInstance();

    return preferences.getBool(_key(code)) ?? false;
  }

  Future<void> acknowledge() async {
    final code = ref.read(geoStatusProvider).value?.countryCode;

    if (code == null) return;

    final preferences = await SharedPreferences.getInstance();

    await preferences.setBool(_key(code), true);

    state = const AsyncData(true);
  }

  String _key(String countryCode) => 'geo_notice_ack_$countryCode';
}
