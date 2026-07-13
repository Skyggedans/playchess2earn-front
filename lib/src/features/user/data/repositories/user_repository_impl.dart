import 'package:playchess2earn/src/features/user/data/datasources/user_remote_datasource.dart';
import 'package:playchess2earn/src/features/user/data/mappers/user_mapper.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

class UserRepositoryImpl implements UserRepository {
  UserRepositoryImpl({
    required this._remoteDataSource,
    required this._authorizedRemoteDataSource,
  });

  final UserRemoteDataSource _remoteDataSource;
  final UserRemoteDataSource _authorizedRemoteDataSource;

  @override
  Future<User> getById(int id) async {
    final response = await _remoteDataSource.getById(id: id);

    return userModelToUser(response);
  }

  @override
  Future<User> getCurrent() async {
    final response = await _authorizedRemoteDataSource.getCurrent();

    return userModelToUser(response);
  }

  @override
  Future<void> create({
    required String email,
    required String nickname,
    required String password,
  }) async {
    await _remoteDataSource.create(
      email: email,
      nickname: nickname,
      password: password,
    );
  }

  @override
  Future<void> confirmEmail({required String token}) async {
    await _remoteDataSource.confirmEmail(token: token);
  }

  @override
  Future<void> resendConfirmation(String email) async {
    await _remoteDataSource.resendConfirmation(email: email);
  }

  @override
  Future<void> update({
    required String nickname,
    String? country,
    String? bio,
    String? firstName,
    String? lastName,
  }) async {
    await _authorizedRemoteDataSource.update(
      nickname: nickname,
      country: country,
      bio: bio,
      firstName: firstName,
      lastName: lastName,
    );
  }

  @override
  Future<void> delete() async {
    await _authorizedRemoteDataSource.delete();
  }

  @override
  Future<void> resetPassword(String email) async {
    await _remoteDataSource.resetPassword(email: email);
  }

  @override
  Future<void> changePassword({
    required String token,
    required String password,
  }) async {
    await _remoteDataSource.changePassword(token: token, password: password);
  }
}
