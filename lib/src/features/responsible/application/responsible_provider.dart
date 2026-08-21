import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/responsible/data/api/responsible_api.dart';
import 'package:playchess2earn/src/features/responsible/data/repositories/responsible_repository_impl.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';
import 'package:playchess2earn/src/features/responsible/domain/repositories/responsible_repository.dart';
import 'package:playchess2earn/src/features/responsible/domain/usecases/cancel_responsible_limit_raise_use_case.dart';
import 'package:playchess2earn/src/features/responsible/domain/usecases/get_responsible_session_pulse_use_case.dart';
import 'package:playchess2earn/src/features/responsible/domain/usecases/get_responsible_state_use_case.dart';
import 'package:playchess2earn/src/features/responsible/domain/usecases/request_responsible_reopen_use_case.dart';
import 'package:playchess2earn/src/features/responsible/domain/usecases/set_reality_check_use_case.dart';
import 'package:playchess2earn/src/features/responsible/domain/usecases/set_responsible_limit_use_case.dart';
import 'package:playchess2earn/src/features/responsible/domain/usecases/start_responsible_break_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'responsible_provider.g.dart';

/// What a limit change turned out to be. The SERVER decides which it was — a
/// value that looks like a lowering to the client may not be, once a raise that
/// came due in the meantime is folded in.
enum ResponsibleLimitOutcome {
  /// In effect now.
  lowered,

  /// Queued, and takes effect in 24 hours.
  raiseScheduled,

  /// Nothing changed: the value asked for is the one already in force.
  unchanged,

  failed,
}

@riverpod
ResponsibleRepository responsibleRepository(Ref ref) {
  return ResponsibleRepositoryImpl(
    api: ResponsibleApi(
      ref.read(authorizedDioProvider),
      baseUrl: AppConfig.baseurl,
    ),
  );
}

@riverpod
GetResponsibleStateUseCase getResponsibleStateUseCase(Ref ref) =>
    GetResponsibleStateUseCase(
      repository: ref.read(responsibleRepositoryProvider),
    );

@riverpod
SetResponsibleLimitUseCase setResponsibleLimitUseCase(Ref ref) =>
    SetResponsibleLimitUseCase(
      repository: ref.read(responsibleRepositoryProvider),
    );

@riverpod
CancelResponsibleLimitRaiseUseCase cancelResponsibleLimitRaiseUseCase(
  Ref ref,
) => CancelResponsibleLimitRaiseUseCase(
  repository: ref.read(responsibleRepositoryProvider),
);

@riverpod
SetRealityCheckUseCase setRealityCheckUseCase(Ref ref) =>
    SetRealityCheckUseCase(repository: ref.read(responsibleRepositoryProvider));

@riverpod
StartResponsibleBreakUseCase startResponsibleBreakUseCase(Ref ref) =>
    StartResponsibleBreakUseCase(
      repository: ref.read(responsibleRepositoryProvider),
    );

@riverpod
RequestResponsibleReopenUseCase requestResponsibleReopenUseCase(Ref ref) =>
    RequestResponsibleReopenUseCase(
      repository: ref.read(responsibleRepositoryProvider),
    );

@riverpod
GetResponsibleSessionPulseUseCase getResponsibleSessionPulseUseCase(Ref ref) =>
    GetResponsibleSessionPulseUseCase(
      repository: ref.read(responsibleRepositoryProvider),
    );

/// The player's own limits and pause.
///
/// keepAlive: every write is fired from `ref.read(...notifier)`, and an
/// autoDispose notifier would be torn down before the awaited request came
/// back — the reason `UserSettingsNotifier` gives.
///
/// Every write replaces the state with what the SERVER returned rather than
/// applying an optimistic guess. A limit change is not a preference: whether it
/// took effect now or waits a day is the server's answer, and a screen that
/// guessed wrong would tell the player their cap had moved when it had not.
@Riverpod(keepAlive: true)
class ResponsibleNotifier extends _$ResponsibleNotifier {
  @override
  Future<ResponsibleState> build() async {
    final user = await ref.watch(currentUserProvider.future);

    if (user == null) {
      return const ResponsibleState();
    }

    return ref.read(getResponsibleStateUseCaseProvider).call();
  }

  Future<ResponsibleLimitOutcome> setLimit({
    required ResponsibleLimitField field,
    required double? capUsd,
  }) async {
    final before = state.value?.limitFor(field);

    try {
      final next = await ref
          .read(setResponsibleLimitUseCaseProvider)
          .call(field: field, capUsd: capUsd);

      state = AsyncData(next);

      final after = next.limitFor(field);

      if (after?.pending != null && after?.pending != before?.pending) {
        return .raiseScheduled;
      }

      if (after?.capUsd == before?.capUsd) {
        return .unchanged;
      }

      return .lowered;
    } catch (_) {
      ref.invalidateSelf();

      return .failed;
    }
  }

  Future<bool> cancelPendingRaise(ResponsibleLimitField field) => _write(
    () =>
        ref.read(cancelResponsibleLimitRaiseUseCaseProvider).call(field: field),
  );

  Future<bool> setRealityCheckMinutes(int? minutes) => _write(
    () => ref.read(setRealityCheckUseCaseProvider).call(minutes: minutes),
  );

  Future<bool> startTimeout(int days) => _write(
    () => ref
        .read(startResponsibleBreakUseCaseProvider)
        .call(kind: .timeout, days: days),
  );

  /// [months] null means permanent.
  Future<bool> startSelfExclusion(int? months) => _write(
    () => ref
        .read(startResponsibleBreakUseCaseProvider)
        .call(kind: .selfExclusion, months: months),
  );

  Future<bool> requestReopen() =>
      _write(() => ref.read(requestResponsibleReopenUseCaseProvider).call());

  Future<bool> _write(Future<ResponsibleState> Function() action) async {
    try {
      state = AsyncData(await action());

      return true;
    } catch (_) {
      // Never lie about what is stored: reload rather than keep a state the
      // server may have refused.
      ref.invalidateSelf();

      return false;
    }
  }
}

/// A short breather the player took from the reminder.
///
/// Local and deliberately not persisted: it is a nudge, not a sanction, and a
/// ten-minute pause that survives a restart would be a timeout under another
/// name — which is a different thing, with its own dialog and its own promise
/// that it cannot be cut short.
///
/// keepAlive: it is started from a dialog that closes immediately afterwards.
@Riverpod(keepAlive: true)
class MoneyPlayPause extends _$MoneyPlayPause {
  static const breather = Duration(minutes: 10);

  @override
  DateTime? build() => null;

  void startBreather() => state = DateTime.now().add(breather);

  void clear() => state = null;
}

/// One flag every money surface reads, mirroring `isRealMoneyAllowedProvider`.
///
/// **Fails open.** `.value` makes both "still loading" and "the request failed"
/// read as unblocked, so a slow or broken `/responsible` can never hide the
/// product. The server refuses regardless — this is what the screen draws, not
/// what anything is trusted on.
@Riverpod(keepAlive: true)
bool isMoneyPlayBlocked(Ref ref) {
  final until = ref.watch(moneyPlayPauseProvider);

  if (until != null && DateTime.now().isBefore(until)) return true;

  return ref.watch(responsibleProvider).value?.isMoneyPlayBlocked ?? false;
}
