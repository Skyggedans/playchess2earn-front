import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/user/domain/enums/challenge_policy.dart';

void main() {
  group('canChallenge', () {
    test('everyone → anyone may challenge, friend or not', () {
      expect(canChallenge(.everyone, isFriend: false), isTrue);
      expect(canChallenge(.everyone, isFriend: true), isTrue);
    });

    test('friends → only friends may challenge', () {
      expect(canChallenge(.friends, isFriend: true), isTrue);
      expect(canChallenge(.friends, isFriend: false), isFalse);
    });

    test('nobody → no one may challenge, not even friends', () {
      expect(canChallenge(.nobody, isFriend: true), isFalse);
      expect(canChallenge(.nobody, isFriend: false), isFalse);
    });
  });

  group('challengePolicyFromWire', () {
    test('maps the known backend wire values', () {
      expect(challengePolicyFromWire('EVERYONE'), ChallengePolicy.everyone);
      expect(challengePolicyFromWire('FRIENDS'), ChallengePolicy.friends);
      expect(challengePolicyFromWire('NOBODY'), ChallengePolicy.nobody);
    });

    test('null, empty and unknown values fall back to everyone', () {
      expect(challengePolicyFromWire(null), ChallengePolicy.everyone);
      expect(challengePolicyFromWire(''), ChallengePolicy.everyone);
      expect(challengePolicyFromWire('WHATEVER'), ChallengePolicy.everyone);
    });
  });
}
