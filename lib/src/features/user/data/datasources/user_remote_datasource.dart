import 'package:dio/dio.dart';
import 'package:http_parser/http_parser.dart';
import 'package:playchess2earn/src/features/user/data/api/user_api.dart';
import 'package:playchess2earn/src/features/user/data/models/user.dart';

class UserRemoteDataSource {
  UserRemoteDataSource(this._userApi, {this._cancelToken});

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

  Future<void> resendConfirmation({required String email}) {
    return _userApi.resendConfirmation(email: email, cancelToken: _cancelToken);
  }

  Future<void> update({
    required String nickname,
    String? country,
    String? bio,
    String? firstName,
    String? lastName,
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

  Future<void> changePassword({
    required String token,
    required String password,
  }) {
    return _userApi.changePassword(
      token: token,
      request: ChangePasswordRequest(password: password),
      cancelToken: _cancelToken,
    );
  }

  Future<UserAvatar> uploadAvatar({
    required List<int> bytes,
    required String filename,
    required String contentType,
  }) {
    return _userApi.uploadAvatar(
      file: MultipartFile.fromBytes(
        bytes,
        filename: filename,
        contentType: MediaType.parse(contentType),
      ),
      cancelToken: _cancelToken,
    );
  }

  Future<void> deleteAvatar() {
    return _userApi.deleteAvatar(cancelToken: _cancelToken);
  }
}
