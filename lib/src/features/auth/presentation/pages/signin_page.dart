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

class SigninPage extends StatelessWidget {
  const SigninPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const _SignInInner();
  }
}

class SignInDialog extends ShakeableDialog {
  const SignInDialog({super.key})
    : super(
        child: const Dialog(
          elevation: 0.0,
          child: SizedBox(width: 300, child: _SignInInner()),
        ),
      );
}

class _SignInInner extends HookConsumerWidget {
  // ignore: unused_element
  const _SignInInner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userNameController = useTextEditingController();
    final passwordController = useTextEditingController();

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        mainAxisSize: .min,
        children: [
          Text(context.l10n.signIn_title, style: context.titleMediumTextStyle),
          SizedBox(
            height: 150,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: SvgPicture.asset('assets/svg/deco3.svg'),
            ),
          ),
          TextField(
            controller: userNameController,
            decoration: InputDecoration(
              hintText: context.l10n.signIn_email,
              prefixIcon: const Icon(Icons.email),
              prefixIconConstraints: BoxConstraints.tight(
                const Size.square(30),
              ),
            ),
          ),
          const Spacer10(),
          TextField(
            controller: passwordController,
            decoration: InputDecoration(
              hintText: context.l10n.signIn_password,
              prefixIcon: const Icon(Icons.password),
              prefixIconConstraints: BoxConstraints.tight(
                const Size.square(30),
              ),
            ),
            obscureText: true,
          ),
          const Spacer10(),
          FilledButton(
            onPressed: () async {
              final userName = userNameController.text.trim();
              final password = passwordController.text.trim();
              final authController = ref.read(authControllerProvider.notifier);

              if (userName.isNotEmpty && password.isNotEmpty) {
                final result = await authController.signInWithPassword(
                  userName,
                  password,
                );

                if (result.hasError) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    ShakeNotification().dispatch(context);
                  });

                  return;
                }

                if (context.mounted) {
                  context.pop();
                }
              } else {
                ShakeNotification().dispatch(context);
              }
            },
            child: Text(context.l10n.signIn_signIn),
          ),
          const Spacer10(),
          Text(context.l10n.signIn_or),
          const Spacer10(),
          SignInButton(
            .google,
            onPressed: () async {
              final result = await ref
                  .read(authControllerProvider.notifier)
                  .signInGoogle();

              if (result.hasError) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  ShakeNotification().dispatch(context);
                });

                return;
              }

              if (context.mounted) {
                context.pop();
              }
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
    );
  }
}
