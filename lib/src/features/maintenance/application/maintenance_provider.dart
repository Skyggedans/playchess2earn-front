import 'dart:async';
import 'dart:math';

import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/api/maintenance_interceptor.dart';
import 'package:playchess2earn/src/features/maintenance/data/api/maintenance_api.dart';
import 'package:playchess2earn/src/features/maintenance/data/mappers/maintenance_mapper.dart';
import 'package:playchess2earn/src/features/maintenance/data/repositories/maintenance_repository_impl.dart';
import 'package:playchess2earn/src/features/maintenance/domain/entities/maintenance_status.dart';
import 'package:playchess2earn/src/features/maintenance/domain/repositories/maintenance_repository.dart';
import 'package:playchess2earn/src/features/maintenance/domain/usecases/get_maintenance_status_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'maintenance_provider.g.dart';

@riverpod
MaintenanceRepository maintenanceRepository(Ref ref) {
  // Authorized, unlike the geo wall's client: a signed-in caller's own frozen
  // game rides along on this payload, and without a token the server can only
  // answer the guest half of it.
  return MaintenanceRepositoryImpl(
    MaintenanceApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
    const MaintenanceMapper(),
  );
}

@riverpod
GetMaintenanceStatusUseCase getMaintenanceStatusUseCase(Ref ref) =>
    GetMaintenanceStatusUseCase(
      maintenanceRepository: ref.read(maintenanceRepositoryProvider),
    );

/// Whether the platform said it is down, asked once at startup.
///
/// Mirrors `geoStatusProvider`: fetched lazily on the first watch rather than in
/// `main()`, so it neither delays first paint nor has to be stubbed in every
/// widget test. It exists so that a session STARTED during a maintenance window
/// sees the wall immediately, instead of after four requests have failed.
///
/// `keepAlive` because the gate must not re-ask on every rebuild.
@Riverpod(keepAlive: true)
Future<MaintenanceStatus> maintenanceStatus(Ref ref) =>
    ref.read(getMaintenanceStatusUseCaseProvider).call();

/// What the network layer has learned about the platform since startup.
///
/// **Fails closed, deliberately** — the exact opposite of `GeoGate`, which is
/// documented as failing open so a backend hiccup can never hide a working
/// product. The trade runs the other way here: a wall that hides a working
/// product is bad, but an app that spins forever against a platform that is
/// plainly gone is worse, and it never explains itself. So this raises a wall
/// only on evidence — the server saying so, or four requests in a row producing
/// no answer at all — and takes it down again the moment one request succeeds.
@Riverpod(keepAlive: true)
class MaintenanceSignalNotifier extends _$MaintenanceSignalNotifier
    implements MaintenanceReporter {
  /// How many answerless requests in a row mean "gone" rather than "flaky".
  ///
  /// Four, not one: a single dropped request is ordinary on a phone changing
  /// networks, and the price of guessing wrong is the whole app disappearing.
  static const int _failureThreshold = 4;

  /// How often the wall asks whether it can come down.
  static const Duration _recheckInterval = Duration(seconds: 15);

  /// Spread added to each re-check, picked afresh every time.
  ///
  /// Without it every client walled off by the same outage would come back in
  /// lockstep, at the same second, against the one endpoint that has to survive
  /// the outage — and again 15 seconds later. The wall would become a load
  /// generator pointed at the thing keeping it informed.
  static const Duration _recheckJitter = Duration(seconds: 10);

  final Random _random = Random();

  Timer? _recheck;
  int _consecutiveFailures = 0;

  @override
  MaintenanceSignal build() {
    ref.onDispose(_stopRecheck);

    return const MaintenanceSignal();
  }

  @override
  void reportDeclared() {
    _consecutiveFailures = 0;

    if (state.kind != MaintenanceKind.scheduled) {
      state = const MaintenanceSignal(kind: .scheduled);
    }

    // The refusal itself carries no ETA and no board — only the status endpoint
    // does, and it is the one thing still answering.
    unawaited(_refresh());
    _startRecheck();
  }

  @override
  void reportFailure() {
    if (state.isDown) return;

    _consecutiveFailures++;

    if (_consecutiveFailures < _failureThreshold) return;

    // Before believing it, ask the one endpoint that survives an outage. That
    // is what separates "the platform is gone" from "one endpoint is broken".
    unawaited(_confirmUnreachable());
  }

  @override
  void reportSuccess() {
    _consecutiveFailures = 0;

    // Something answered, so "unreachable" is simply false. A DECLARED outage is
    // not withdrawn on this evidence: the status endpoint answers throughout one,
    // and that answer must not take down the wall it is describing.
    if (state.kind == MaintenanceKind.unreachable) {
      _clear();
    }
  }

  Future<void> _confirmUnreachable() async {
    try {
      final status = await ref.read(getMaintenanceStatusUseCaseProvider).call();

      if (status.enabled) {
        state = MaintenanceSignal(kind: .scheduled, status: status);
        _startRecheck();

        return;
      }

      // It answered and says it is fine, so the failures were something else.
      _consecutiveFailures = 0;
    } catch (_) {
      state = const MaintenanceSignal(kind: .unreachable);
      _startRecheck();
    }
  }

  Future<void> _refresh() async {
    try {
      final status = await ref.read(getMaintenanceStatusUseCaseProvider).call();

      if (!status.enabled) {
        _clear();

        return;
      }

      state = MaintenanceSignal(kind: .scheduled, status: status);
    } catch (_) {
      // Still nothing. Leave the wall exactly as it is: an outage that stops
      // answering questions about itself is still an outage.
    }
  }

  /// Self-rescheduling rather than periodic, so each wait gets its own spread.
  void _startRecheck() {
    if (_recheck != null) return;

    _recheck = Timer(_nextWait(), _onRecheckDue);
  }

  void _onRecheckDue() {
    _recheck = null;

    unawaited(
      _retry().whenComplete(() {
        // Only keep asking while the wall is still up.
        if (state.isDown) _startRecheck();
      }),
    );
  }

  Duration _nextWait() =>
      _recheckInterval +
      Duration(milliseconds: _random.nextInt(_recheckJitter.inMilliseconds));

  Future<void> _retry() async {
    try {
      final status = await ref.read(getMaintenanceStatusUseCaseProvider).call();

      if (status.enabled) {
        state = MaintenanceSignal(kind: .scheduled, status: status);

        return;
      }

      _clear();
    } catch (_) {
      // Nothing yet. The timer will ask again.
    }
  }

  void _clear() {
    _stopRecheck();
    _consecutiveFailures = 0;
    state = const MaintenanceSignal();
    ref.invalidate(maintenanceStatusProvider);
  }

  void _stopRecheck() {
    _recheck?.cancel();
    _recheck = null;
  }
}
