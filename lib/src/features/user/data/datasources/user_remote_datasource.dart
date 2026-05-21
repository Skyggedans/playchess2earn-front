import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/network/api/api.dart';
import 'package:playchess2earn/src/features/user/data/models/user.dart';

class UserRemoteDataSource {
  UserRemoteDataSource(this._restClient, {CancelToken? cancelToken})
    : _cancelToken = cancelToken;

  final RestClient _restClient;
  final CancelToken? _cancelToken;

  Future<UserModel> getById({required int id}) {
    return _restClient.getUserById(id: id, cancelToken: _cancelToken);
  }

  Future<UserModel> getCurrent() {
    return _restClient.getCurrentUser(cancelToken: _cancelToken);
  }

  Future<void> create({
    required String email,
    required String nickname,
    required String password,
  }) {
    return _restClient.createUser(
      request: CreateUserRequest(
        email: email,
        nickname: nickname,
        password: password,
      ),
      cancelToken: _cancelToken,
    );
  }

  Future<void> confirmEmail({required String token}) {
    return _restClient.confirmEmail(token: token, cancelToken: _cancelToken);
  }

  Future<void> update({
    required String nickname,
    required String country,
    required String bio,
    required String firstName,
    required String lastName,
  }) {
    return _restClient.updateUser(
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

  Future<void> delete() {
    return _restClient.deleteUser(cancelToken: _cancelToken);
  }

  Future<void> resetPassword({required String email}) {
    return _restClient.resetPassword(email: email, cancelToken: _cancelToken);
  }

  Future<void> changePassword({required String password}) {
    return _restClient.changePassword(
      request: ChangePasswordRequest(password: password),
      cancelToken: _cancelToken,
    );
  }
}
