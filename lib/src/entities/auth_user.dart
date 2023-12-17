import 'package:googleapis/people/v1.dart';

class AuthUser {
  final String? nickname;
  final String? email;
  final String? photoUrl;
  final String accessToken;

  AuthUser({
    this.nickname,
    this.email,
    this.photoUrl,
    required this.accessToken,
  });

  factory AuthUser.fromGoogleApisPerson(Person person, String accessToken) =>
      AuthUser(
        nickname: person.names?.first.displayName,
        email: person.emailAddresses?.first.value,
        photoUrl: person.photos?.first.url,
        accessToken: accessToken,
      );

  AuthUser copyWith({String? accessToken}) {
    return AuthUser(
      nickname: nickname,
      email: email,
      photoUrl: photoUrl,
      accessToken: accessToken ?? this.accessToken,
    );
  }
}
