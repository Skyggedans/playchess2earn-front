import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/user/data/api/user_api.dart';
import 'package:playchess2earn/src/features/user/data/models/user.dart';

class UserRemoteDataSource {
  UserRemoteDataSource(this._userApi, {CancelToken? cancelToken})
    : _cancelToken = cancelToken;

  final UserApi _userApi;
  final CancelToken? _cancelToken;

  Future<UserModel> getById({required int id}) {
    return _userApi.getUserById(id: id, cancelToken: _cancelToken);
  }

  Future<UserModel> getCurrent() {
    return _userApi.getCurrentUser(cancelToken: _cancelToken);
  }

  Future<void> create({
    required String email,
    required String nickname,
    required String password,
  }) {
    return _userApi.createUser(
      request: CreateUserRequest(
        email: email,
        nickname: nickname,
        password: password,
      ),
      cancelToken: _cancelToken,
    );
  }

  Future<void> confirmEmail({required String token}) {
    return _userApi.confirmEmail(token: token, cancelToken: _cancelToken);
  }

  Future<void> update({
    required String nickname,
    required String country,
    required String bio,
    required String firstName,
    required String lastName,
  }) {
    return _userApi.updateUser(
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
    return _userApi.deleteUser(cancelToken: _cancelToken);
  }

  Future<void> resetPassword({required String email}) {
    return _userApi.resetPassword(email: email, cancelToken: _cancelToken);
  }

  Future<void> changePassword({required String password}) {
    return _userApi.changePassword(
      request: ChangePasswordRequest(password: password),
      cancelToken: _cancelToken,
    );
  }
}
