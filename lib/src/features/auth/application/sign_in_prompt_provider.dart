import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sign_in_prompt_provider.g.dart';

/// A one-shot request to open the sign-in dialog. Raised when a signed-out user
/// is bounced off a protected route (the router guard redirects them to home and
/// sets this); the shell listens, opens the dialog over home, and [consume]s it.
@riverpod
class SignInPrompt extends _$SignInPrompt {
  @override
  bool build() => false;

  void request() => state = true;

  void consume() => state = false;
}
