import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_signin_button/button_list.dart';
import 'package:flutter_signin_button/button_view.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class SigninScreen extends StatelessWidget {
  const SigninScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _SignInInner(),
    );
  }
}

class _SignInInner extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      // color: Theme.of(context).colorScheme.secondary,
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Flex(
          direction: Axis.vertical,
          children: [
            const Text(
              'Sign in to your account',
              style: TextStyle(
                fontSize: 20,
              ),
            ),
            const Expanded(
              child: SizedBox.expand(),
            ),
            const TextField(
              decoration: InputDecoration(
                hintText: 'E-mail',
                prefixIcon: Icon(Icons.email),
              ),
            ),
            const SizedBox(
              height: 10,
            ),
            const TextField(
              decoration: InputDecoration(
                hintText: 'Password',
                prefixIcon: Icon(Icons.password),
              ),
              obscureText: true,
            ),
            const SizedBox(
              height: 10,
            ),
            const Text('OR'),
            const SizedBox(
              height: 10,
            ),
            SignInButton(
              Buttons.Google,
              onPressed: () async {
                try {
                  await ref
                      .read(authControllerProvider.notifier)
                      .signInGoogle();

                  if (context.mounted) Navigator.pop(context);
                } catch (error) {
                  print(error);
                }
              },
            ),
            const SizedBox(
              height: 10,
            ),
            SignInButton(
              Buttons.Facebook,
              onPressed: () {},
            ),
            const SizedBox(
              height: 10,
            ),
            SignInButton(
              Buttons.Microsoft,
              onPressed: () {},
            ),
            const SizedBox(
              height: 10,
            ),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Don\'t have an account?'),
                SizedBox(
                  width: 10,
                ),
                InkWell(
                  child: Text(
                    'Sign up',
                    style: TextStyle(
                      color: Colors.blue,
                    ),
                  ),
                  // onTap: () {},
                )
              ],
            ),
          ],
        ),
      ),
    );
  }
}

void showSignInDialog(BuildContext context, void Function() signIn) {
  unawaited(showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: '',
    pageBuilder: (context, animation, secondaryAnimation) => Dialog(
      child: SizedBox(
        height: 450,
        width: 300,
        child: _SignInInner(),
      ),
    ),
  ));
}
