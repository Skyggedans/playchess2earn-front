import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/password_strength.dart';

void main() {
  group('passwordScore', () {
    test('empty password scores 0 and is not strong', () {
      expect(passwordScore(''), 0);
      expect(isPasswordStrong(''), isFalse);
    });

    test('8 lowercase letters satisfies only the length criterion', () {
      expect(PasswordCriterion.length.isSatisfiedBy('abcdefgh'), isTrue);
      expect(PasswordCriterion.letterCase.isSatisfiedBy('abcdefgh'), isFalse);
      expect(PasswordCriterion.number.isSatisfiedBy('abcdefgh'), isFalse);
      expect(passwordScore('abcdefgh'), 1);
    });

    test('mixed case without a number/symbol scores 2', () {
      expect(passwordScore('Abcdefgh'), 2);
      expect(isPasswordStrong('Abcdefgh'), isFalse);
    });

    test('long, mixed case, with a digit is strong (score 3)', () {
      expect(passwordScore('Abcdef12'), 3);
      expect(isPasswordStrong('Abcdef12'), isTrue);
    });

    test('a symbol counts for the number/symbol criterion', () {
      expect(PasswordCriterion.number.isSatisfiedBy('Abcdefg!'), isTrue);
      expect(passwordScore('Abcdefg!'), 3);
    });

    test(
      'short but otherwise strong password is not strong (length fails)',
      () {
        expect(PasswordCriterion.length.isSatisfiedBy('Abc1'), isFalse);
        expect(passwordScore('Abc1'), 2);
        expect(isPasswordStrong('Abc1'), isFalse);
      },
    );

    test('single-case letters fail the mixed-case criterion', () {
      expect(PasswordCriterion.letterCase.isSatisfiedBy('ABCDEFG1'), isFalse);
      expect(passwordScore('ABCDEFG1'), 2);
    });
  });
}
