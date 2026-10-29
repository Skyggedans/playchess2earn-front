import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/settings/data/api/settings_api.dart';
import 'package:playchess2earn/src/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/settings_repository.dart';
import 'package:playchess2earn/src/features/settings/domain/usecases/get_user_settings_use_case.dart';
import 'package:playchess2earn/src/features/settings/domain/usecases/update_user_settings_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'settings_provider.g.dart';

@riverpod
SettingsRepository settingsRepository(Ref ref) => SettingsRepositoryImpl(
  api: SettingsApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetUserSettingsUseCase getUserSettingsUseCase(Ref ref) =>
    GetUserSettingsUseCase(repository: ref.read(settingsRepositoryProvider));

@riverpod
UpdateUserSettingsUseCase updateUserSettingsUseCase(Ref ref) =>
    UpdateUserSettingsUseCase(repository: ref.read(settingsRepositoryProvider));

/// Bumped after every successful settings save; the Settings page listens to
/// it to flash the "Saved" toast. Shared by the settings autosave and the
/// profile-section save so both surfaces confirm the same way.
///
/// keepAlive: bumps arrive from `ref.read(...notifier)` with no listener at
/// the time of the write, so an autoDispose notifier could be recreated
/// between the bump and the page's listen, losing the tick.
@Riverpod(keepAlive: true)
class SettingsSavedTick extends _$SettingsSavedTick {
  @override
  int build() => 0;

  void bump() => state++;
}

/// Bumped after every settings save that failed; the Settings page listens to
/// it to flash the error toast. Separate from [SettingsSavedTick] rather than a
/// flag on it so a listener can react to one without re-checking the other.
///
/// keepAlive: for the same reason [SettingsSavedTick] is — the bump arrives
/// from a `ref.read(...notifier)` with no listener at the time of the write.
@Riverpod(keepAlive: true)
class SettingsSaveFailedTick extends _$SettingsSaveFailedTick {
  @override
  int build() => 0;

  void bump() => state++;
}

/// The signed-in user's settings with optimistic autosave: [save] applies the
/// new value to the UI immediately, then persists the whole object. On
/// failure the state reloads from the server so the controls never lie about
/// what is stored.
///
/// keepAlive: saves are fired from `ref.read(...notifier)`; an autoDispose
/// notifier would be torn down before the awaited PUT completes.
///
/// Rebuilt whenever the signed-in user changes, because being kept alive it
/// would otherwise hand one account's settings to the next: the web app does
/// not reload on a sign-out. Keyed on the id alone, so refreshing the same
/// user's profile does not refetch.
///
/// Fetched only for a signed-in player, once the session has resolved. A
/// sign-out fails with a [StateError] instead, so a read made then never waits
/// for whoever signs in next, and no `GET /settings` goes out without a token:
/// its 401 would set off a token refresh that, landing after the next sign-in,
/// wipes that player's tokens. An [Error], so Riverpod does not retry it.
@Riverpod(keepAlive: true)
class UserSettingsNotifier extends _$UserSettingsNotifier {
  @override
  Future<UserSettings> build() async {
    final userId = await ref.watch(
      currentUserProvider.selectAsync((user) => user?.id),
    );

    if (userId == null) {
      throw StateError('No player is signed in, so there are no settings.');
    }

    return ref.read(getUserSettingsUseCaseProvider).call();
  }

  Future<void> save(UserSettings settings) async {
    state = AsyncData(settings);

    try {
      await ref
          .read(updateUserSettingsUseCaseProvider)
          .call(settings: settings);

      ref.read(settingsSavedTickProvider.notifier).bump();
    } catch (_) {
      ref.read(settingsSaveFailedTickProvider.notifier).bump();
      ref.invalidateSelf();
    }
  }
}
