import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';

part 'user.freezed.dart';

@Freezed(toJson: false, fromJson: false)
abstract class User with _$User {
  const factory User({
    required int id,
    required String email,
    required String nickname,
    // required List<Role> roles,
    String? country,
    String? bio,
    String? firstName,
    String? lastName,
    String? fide,
    String? uscf,
    String? ecf,
    String? twitch,
    String? youtube,
    String? x,
    String? discord,
    bool? enabled,
    String? avatarUrl,
    int? rating,
    int? reputation,
    int? createdAt,
    int? timePlayedMs,
    int? gamesCompleted,
    int? gamesStarted,
    @Default(ChallengePolicy.everyone) ChallengePolicy challengePolicy,
  }) = _User;
}
