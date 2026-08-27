import 'package:playchess2earn/src/features/auth/integration/auth_adapter.dart';
import 'package:playchess2earn/src/features/user/application/providers.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/delete_account_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/remove_avatar_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/upload_avatar_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/usecases/update_profile_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'profile_actions_provider.g.dart';

@riverpod
UpdateProfileUseCase updateProfileUseCase(Ref ref) =>
    UpdateProfileUseCase(repository: ref.read(userUserRepositoryProvider));

@riverpod
DeleteAccountUseCase deleteAccountUseCase(Ref ref) =>
    DeleteAccountUseCase(repository: ref.read(userUserRepositoryProvider));

@riverpod
UploadAvatarUseCase uploadAvatarUseCase(Ref ref) =>
    UploadAvatarUseCase(repository: ref.read(userUserRepositoryProvider));

@riverpod
RemoveAvatarUseCase removeAvatarUseCase(Ref ref) =>
    RemoveAvatarUseCase(repository: ref.read(userUserRepositoryProvider));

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

  /// Stores a new avatar, then re-fetches the signed-in user.
  ///
  /// One refresh covers all three places the picture shows: the settings tile
  /// reads `currentUserProvider`, the app-bar button reads the auth controller
  /// underneath it, and the profile header is handed the same user.
  Future<void> uploadAvatar({
    required List<int> bytes,
    required String filename,
    required String contentType,
  }) async {
    await ref
        .read(uploadAvatarUseCaseProvider)
        .call(bytes: bytes, filename: filename, contentType: contentType);

    refreshCurrentUser(ref);
  }

  Future<void> removeAvatar() async {
    await ref.read(removeAvatarUseCaseProvider).call();

    refreshCurrentUser(ref);
  }

  /// Closes the account on the backend, then ends the local session.
  Future<void> deleteAccount() async {
    await ref.read(deleteAccountUseCaseProvider).call();
    await signOutCurrentUser(ref);
  }
}
