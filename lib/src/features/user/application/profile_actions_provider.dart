import 'package:playchess2earn/src/features/auth/integration/auth_adapter.dart';
import 'package:playchess2earn/src/features/user/application/providers.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/delete_account_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/update_profile_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_actions_provider.g.dart';

@riverpod
UpdateProfileUseCase updateProfileUseCase(Ref ref) =>
    UpdateProfileUseCase(repository: ref.read(userUserRepositoryProvider));

@riverpod
DeleteAccountUseCase deleteAccountUseCase(Ref ref) =>
    DeleteAccountUseCase(repository: ref.read(userUserRepositoryProvider));

/// Profile mutations fired from the Settings screen.
///
/// keepAlive: actions are fired from `ref.read(...notifier)` with no listener,
/// so an autoDispose notifier would be disposed before the awaited request
/// completes — making the post-await refresh a no-op.
@Riverpod(keepAlive: true)
class ProfileActions extends _$ProfileActions {
  @override
  void build() {}

  /// Saves the editable profile fields, then re-fetches the signed-in user.
  Future<void> updateProfile({
    required String nickname,
    String? country,
    String? bio,
    String? firstName,
    String? lastName,
  }) async {
    await ref
        .read(updateProfileUseCaseProvider)
        .call(
          nickname: nickname,
          country: country,
          bio: bio,
          firstName: firstName,
          lastName: lastName,
        );

    refreshCurrentUser(ref);
  }

  /// Closes the account on the backend, then ends the local session.
  Future<void> deleteAccount() async {
    await ref.read(deleteAccountUseCaseProvider).call();
    await signOutCurrentUser(ref);
  }
}
