import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/data/models/user.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';

class UserRepository {
  UserRepository(this.ref) {
    ref.onDispose(() => _cancelToken.cancel());
  }

  final Ref ref;

  final _cancelToken = CancelToken();

  RestClient get restClient => ref.read(restClientProvider());

  RestClient get restClientAuthorized =>
      ref.read(restClientProvider(authorized: true));

  Future<User> getById(int id) async {
    final response = await restClient.getUserById(
      id: id,
      cancelToken: _cancelToken,
    );

    return response.toEntity();
  }

  Future<User> getCurrent() async {
    final response = await restClientAuthorized.getCurrentUser(
      cancelToken: _cancelToken,
    );

    return response.toEntity();
  }

  Future<void> create({
    required String email,
    required String nickname,
    required String password,
  }) async {
    await restClient.createUser(
      request: CreateUserRequest(
        email: email,
        nickname: nickname,
        password: password,
      ),
      cancelToken: _cancelToken,
    );
  }

  Future<void> confirmEmail({required String token}) async {
    await restClient.confirmEmail(token: token, cancelToken: _cancelToken);
  }

  Future<void> update({
    required String nickname,
    required String country,
    required String bio,
    required String firstName,
    required String lastName,
  }) async {
    await restClient.updateUser(
      request: UpdateUserRequest(
        nickname: nickname,
        country: country,
        bio: bio,
        firstName: firstName,
        lastName: lastName,
      ),
      cancelToken: _cancelToken,
    );
  }

  Future<void> delete() async {
    await restClient.deleteUser(cancelToken: _cancelToken);
  }

  Future<void> resetPassword(String email) async {
    await restClient.resetPassword(email: email, cancelToken: _cancelToken);
  }

  Future<void> changePassword(String password) async {
    await restClient.changePassword(
      request: ChangePasswordRequest(password: password),
      cancelToken: _cancelToken,
    );
  }
}
