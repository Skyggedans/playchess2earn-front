import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart' hide NavigatorDtx;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/widgets/common/shakeable_dialog.dart';
import 'package:playchess2earn/src/core/widgets/common/spacers.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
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

  void _handleResult(BuildContext context, AsyncValue<void> result) {
    if (result.hasError) {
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
    final isBusy = ref.watch(authControllerProvider).isLoading;

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: .min,
          children: [
            Text(
              context.l10n.signIn_title,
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
                hintText: context.l10n.signIn_email,
                prefixIcon: const Icon(Icons.email),
                prefixIconConstraints: BoxConstraints.tight(
                  const Size.square(30),
                ),
              ),
              keyboardType: TextInputType.emailAddress,
              validator: (text) {
                final value = text?.trim() ?? '';

                if (value.isEmpty || !value.contains('@')) {
                  return context.l10n.signIn_invalidEmail;
                }

                return null;
              },
            ),
            const Spacer10(),
            TextFormField(
              controller: passwordController,
              decoration: InputDecoration(
                hintText: context.l10n.signIn_password,
                prefixIcon: const Icon(Icons.password),
                prefixIconConstraints: BoxConstraints.tight(
                  const Size.square(30),
                ),
              ),
              obscureText: true,
              validator: (text) {
                if (text == null || text.trim().isEmpty) {
                  return context.l10n.signIn_passwordRequired;
                }

                return null;
              },
            ),
            const Spacer10(),
            FilledButton(
              onPressed: isBusy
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

                      final result = await authController.signInWithPassword(
                        userName,
                        password,
                      );

                      if (context.mounted) _handleResult(context, result);
                    },
              child: isBusy && pendingAction.value == _SignInAction.password
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(context.l10n.signIn_signIn),
            ),
            const Spacer10(),
            Text(context.l10n.signIn_or),
            const Spacer10(),
            if (isBusy && pendingAction.value == _SignInAction.google)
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
                  if (isBusy) return;

                  pendingAction.value = _SignInAction.google;

                  final result = await ref
                      .read(authControllerProvider.notifier)
                      .signInGoogle();

                  if (context.mounted) _handleResult(context, result);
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
                Text(context.l10n.signIn_noAccount),
                const Spacer10(),
                TextButton(
                  onPressed: () {
                    context.pushReplacement('/signup');
                  },
                  child: Text(
                    context.l10n.signIn_signUp,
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
