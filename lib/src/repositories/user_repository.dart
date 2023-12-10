import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/api_provider.dart';

class UserRepository {
  UserRepository(this.ref);

  final Ref ref;

  RestClient get restClient => ref.read(restClientProvider);

  Future<User> getById(int id) async {
    final userApi = await restClient.getUserById(id: id);

    return User.fromModel(userApi);
  }

  Future<User> getCurrent() async {
    final userApi = await restClient.getCurrentUser();

    return User.fromModel(userApi);
  }

  Future<void> create({
    required String email,
    required String nickname,
    required String password,
  }) async {
    await restClient.createUser(
      user: CreateUserModel(
        email: email,
        nickname: nickname,
        password: password,
      ),
    );
  }

  Future<void> update({
    required String nickname,
    required String country,
    required String bio,
    required String firstName,
    required String lastName,
  }) async {
    await restClient.updateUser(
      user: UpdateUserModel(
        nickname: nickname,
        country: country,
        bio: bio,
        firstName: firstName,
        lastName: lastName,
      ),
    );
  }

  Future<void> delete() async {
    await restClient.deleteUser();
  }

  Future<void> confirmEmail(String token) async {
    await restClient.confirmEmail(token: token);
  }

  Future<void> resetPassword(String email) async {
    await restClient.resetPassword(email: email);
  }

  Future<void> changePassword(String password) async {
    await restClient.changePassword(
        passwordChange: ChangePasswordModel(password: password));
  }
}
