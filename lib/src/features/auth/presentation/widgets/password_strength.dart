/// The three password-strength criteria from the Auth mockup (`auth-bits.jsx`).
/// A password's score is how many it satisfies (0–3), which drives both the
/// meter colour and the reset-password CTA gate.
enum PasswordCriterion { length, letterCase, number }

extension PasswordCriterionX on PasswordCriterion {
  bool isSatisfiedBy(String password) => switch (this) {
    .length => password.length >= 8,
    .letterCase =>
      password.contains(RegExp('[a-z]')) && password.contains(RegExp('[A-Z]')),
    .number => password.contains(RegExp(r'[\d\W]')),
  };
}

/// How many criteria [password] satisfies (0–3).
int passwordScore(String password) =>
    PasswordCriterion.values.where((c) => c.isSatisfiedBy(password)).length;

/// A password is "strong enough" once it satisfies every criterion.
bool isPasswordStrong(String password) =>
    passwordScore(password) == PasswordCriterion.values.length;
