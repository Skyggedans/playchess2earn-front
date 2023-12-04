import 'package:googleapis/people/v1.dart';
import 'package:googleapis_auth/googleapis_auth.dart';
import 'package:http/http.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/services/services.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'google_signin_provider.g.dart';

@riverpod
SignInService googleSignIn(GoogleSignInRef ref) {
  return GoogleSignInService();
}

@riverpod
Raw<Stream<AuthUser?>> googleAuthUser(GoogleAuthUserRef ref) {
  final googleSignIn = ref.watch(googleSignInProvider);
  final tokenChanges = googleSignIn.accessTokenChanges;

  return tokenChanges.asyncMap((token) async => _getAuthUserFromToken(token));
}

Future<AuthUser?> _getAuthUserFromToken(String? accessToken) async {
  if (accessToken == null) {
    return null;
  }

  final credentials = AccessCredentials(
    AccessToken(
      'Bearer',
      accessToken,
      DateTime.now().toUtc().add(const Duration(days: 365)),
    ),
    null, // We don't have a refreshToken
    [],
  );

  final httpClient = authenticatedClient(Client(), credentials);
  final peopleApi = PeopleServiceApi(httpClient);

  final person = await peopleApi.people.get(
    'people/me',
    personFields: 'emailAddresses,names,nicknames,photos',
  );

  final authUser = AuthUser.fromGoogleApisPerson(person);

  return authUser.copyWith(accessToken: accessToken);
}
