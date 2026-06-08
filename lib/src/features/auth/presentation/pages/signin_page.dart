import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart' hide NavigatorDtx;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/widgets/common/shakeable_dialog.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';
import 'package:sign_in_button/sign_in_button.dart';

enum _SignInAction { password, google }

class SigninPage extends StatelessWidget {
  const SigninPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _SignInInner();
  }
}

class SignInDialog extends ShakeableDialog {
  SignInDialog({super.key})
    : super(
        child: Dialog(
          elevation: 0.0,
          child: SizedBox(width: 300, child: _SignInInner()),
        ),
      );
}

class _SignInInner extends HookConsumerWidget {
  // ignore: unused_element
  _SignInInner();

  final _formKey = GlobalKey<FormState>();

  String? _errorMessage(BuildContext context, Object? error) {
    final l10n = context.t;

    return switch (error) {
      InvalidCredentialsException() => l10n.auth.signIn.errorInvalidCredentials,
      NetworkException() => l10n.auth.signIn.errorNetwork,
      ServerException() => l10n.auth.signIn.errorServer,
      SignInCancelledException() => null,
      _ => l10n.auth.signIn.errorUnknown,
    };
  }

  void _handleResult(
    BuildContext context,
    AsyncValue<void> result,
    ValueNotifier<String?> errorMessage,
  ) {
    if (result.hasError) {
      // The user aborted the flow (e.g. closed the OAuth window) — not an
      // error to report: no shake, no message, just stay on the form.
      if (result.error is SignInCancelledException) return;

      errorMessage.value = _errorMessage(context, result.error);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        ShakeNotification().dispatch(context);
      });

      return;
    }

    context.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userNameController = useTextEditingController();
    final passwordController = useTextEditingController();
    final pendingAction = useState<_SignInAction?>(null);
    final errorMessage = useState<String?>(null);
    final isBusy = useState(false);

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: .min,
          children: [
            Text(
              context.t.auth.signIn.title,
              style: context.titleMediumTextStyle,
            ),
            SizedBox(
              height: 150,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SvgPicture.asset('assets/svg/deco3.svg'),
              ),
            ),
            TextFormField(
              controller: userNameController,
              decoration: InputDecoration(
                hintText: context.t.auth.signIn.email,
                prefixIcon: const Icon(Icons.email),
                prefixIconConstraints: BoxConstraints.tight(
                  const Size.square(30),
                ),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (text) {
                final value = text?.trim() ?? '';

                if (value.isEmpty || !value.contains('@')) {
                  return context.t.auth.signIn.invalidEmail;
                }

                return null;
              },
            ),
            const Spacer10(),
            TextFormField(
              controller: passwordController,
              decoration: InputDecoration(
                hintText: context.t.auth.signIn.password,
                prefixIcon: const Icon(Icons.password),
                prefixIconConstraints: BoxConstraints.tight(
                  const Size.square(30),
                ),
              ),
              obscureText: true,
              validator: (text) {
                if (text == null || text.trim().isEmpty) {
                  return context.t.auth.signIn.passwordRequired;
                }

                return null;
              },
            ),
            const Spacer10(),
            if (errorMessage.value != null) ...[
              Text(
                errorMessage.value!,
                textAlign: .center,
                style: TextStyle(color: context.colorScheme.error),
              ),
              const Spacer10(),
            ],
            FilledButton(
              onPressed: isBusy.value
                  ? null
                  : () async {
                      final userName = userNameController.text.trim();
                      final password = passwordController.text.trim();
                      final authController = ref.read(
                        authControllerProvider.notifier,
                      );

                      if (!_formKey.currentState!.validate()) {
                        ShakeNotification().dispatch(context);

                        return;
                      }

                      pendingAction.value = _SignInAction.password;
                      errorMessage.value = null;
                      isBusy.value = true;

                      final result = await authController.signInWithPassword(
                        userName,
                        password,
                      );

                      if (!context.mounted) return;

                      isBusy.value = false;
                      _handleResult(context, result, errorMessage);
                    },
              child:
                  isBusy.value && pendingAction.value == _SignInAction.password
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(context.t.auth.signIn.signIn),
            ),
            const Spacer10(),
            Text(context.t.auth.signIn.or),
            const Spacer10(),
            if (isBusy.value && pendingAction.value == _SignInAction.google)
              const SizedBox(
                height: 40,
                child: Center(
                  child: SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              )
            else
              SignInButton(
                .google,
                onPressed: () async {
                  if (isBusy.value) return;

                  pendingAction.value = _SignInAction.google;
                  errorMessage.value = null;
                  isBusy.value = true;

                  final result = await ref
                      .read(authControllerProvider.notifier)
                      .signInGoogle();

                  if (!context.mounted) return;

                  isBusy.value = false;
                  _handleResult(context, result, errorMessage);
                },
              ),
            const Spacer10(),
            SignInButton(.facebook, onPressed: () {}),
            const Spacer10(),
            SignInButton(.microsoft, onPressed: () {}),
            const Spacer10(),
            Row(
              mainAxisAlignment: .center,
              children: [
                Text(context.t.auth.signIn.noAccount),
                const Spacer10(),
                TextButton(
                  onPressed: () {
                    context.pushReplacement('/signup');
                  },
                  child: Text(
                    context.t.auth.signIn.signUp,
                    style: const TextStyle(color: Colors.blue),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
