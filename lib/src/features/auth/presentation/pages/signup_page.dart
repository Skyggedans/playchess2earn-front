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

class SignUpPage extends StatelessWidget {
  const SignUpPage({super.key});

  @override
  Widget build(BuildContext context) {
    return _SignUpInner();
  }
}

class SignUpDialog extends ShakeableDialog {
  SignUpDialog({super.key})
    : super(
        child: Dialog(
          elevation: 0.0,
          child: SizedBox(width: 350, child: _SignUpInner()),
        ),
      );
}

class _SignUpInner extends HookConsumerWidget {
  // ignore: unused_element
  _SignUpInner();

  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userNameController = useTextEditingController();
    final emailController = useTextEditingController();
    final passwordController = useTextEditingController();
    final confirmPasswordController = useTextEditingController();
    final isSignUpComplete = useState(false);

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: !isSignUpComplete.value
          ? Form(
              key: _formKey,
              child: Column(
                mainAxisSize: .min,
                children: [
                  Text(
                    context.t.auth.signUp.title,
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
                      hintText: context.t.auth.signUp.userName,
                      prefixIcon: const Icon(Icons.person),
                      prefixIconConstraints: BoxConstraints.tight(
                        const Size.square(30),
                      ),
                    ),
                    keyboardType: TextInputType.name,
                    validator: (text) {
                      if (text == null || text.length < 5 || text.length > 16) {
                        return context.t.auth.signUp.invalidUserNameLength;
                      }

                      return null;
                    },
                  ),
                  const Spacer10(),
                  TextFormField(
                    controller: emailController,
                    decoration: InputDecoration(
                      hintText: context.t.auth.signUp.email,
                      prefixIcon: const Icon(Icons.email),
                      prefixIconConstraints: BoxConstraints.tight(
                        const Size.square(30),
                      ),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (text) {
                      if (text == null || text.isEmpty || !text.contains('@')) {
                        return context.t.auth.signUp.invalidEmail;
                      }

                      return null;
                    },
                  ),
                  const Spacer10(),
                  TextFormField(
                    controller: passwordController,
                    decoration: InputDecoration(
                      hintText: context.t.auth.signUp.password,
                      prefixIcon: const Icon(Icons.password),
                      prefixIconConstraints: BoxConstraints.tight(
                        const Size.square(30),
                      ),
                    ),
                    obscureText: true,
                    validator: (text) {
                      if (text == null || text.length < 5) {
                        return context.t.auth.signUp.passwordTooShort;
                      }

                      return null;
                    },
                  ),
                  const Spacer10(),
                  TextFormField(
                    controller: confirmPasswordController,
                    decoration: InputDecoration(
                      hintText: context.t.auth.signUp.confirmPassword,
                      prefixIcon: const Icon(Icons.password),
                      prefixIconConstraints: BoxConstraints.tight(
                        const Size.square(30),
                      ),
                    ),
                    obscureText: true,
                    validator: (text) {
                      if (text != passwordController.text) {
                        return context.t.auth.signUp.passwordsDontMatch;
                      }

                      return null;
                    },
                  ),
                  const Spacer10(),
                  FilledButton(
                    onPressed: () async {
                      final userName = userNameController.text.trim();
                      final email = emailController.text.trim();
                      final password = passwordController.text.trim();

                      if (_formKey.currentState!.validate()) {
                        final authController = ref.read(
                          authControllerProvider.notifier,
                        );

                        final result = await authController.signUp(
                          userName,
                          email,
                          password,
                        );

                        isSignUpComplete.value = !result.hasError;

                        if (result.hasError) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            ShakeNotification().dispatch(context);
                          });
                        }
                      } else {
                        ShakeNotification().dispatch(context);
                      }
                    },
                    child: Text(context.t.auth.signUp.signUp),
                  ),
                  const Spacer10(),
                  TextButton(
                    onPressed: () {
                      context.go('/terms');
                    },
                    child: Text(
                      context.t.auth.signUp.terms,
                      style: const TextStyle(color: Colors.blue),
                    ),
                  ),
                ],
              ),
            )
          : SizedBox(
              height: 300,
              child: Column(
                crossAxisAlignment: .center,
                children: [
                  Text(
                    context.t.auth.signUp.congrats,
                    style: context.titleMediumTextStyle,
                  ),
                  SizedBox(
                    height: 150,
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: SvgPicture.asset('assets/svg/deco3.svg'),
                    ),
                  ),
                  Text(
                    context.t.auth.signUp.emailSent(
                      email: emailController.text.trim(),
                    ),
                    textAlign: .center,
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () async {
                      if (context.mounted) {
                        context.pushReplacement('/signin');
                      }
                    },
                    child: Text(context.t.common.ok),
                  ),
                ],
              ),
            ),
    );
  }
}
