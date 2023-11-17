import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_signin_button/button_list.dart';
import 'package:flutter_signin_button/button_view.dart';
import 'package:google_sign_in/google_sign_in.dart';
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
    final googleSignIn = ref.watch(googleSignInProvider);

    return Container(
      color: Theme.of(context).colorScheme.secondary,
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
            const SizedBox(
              height: 40,
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'E-mail',
                ),
              ),
            ),
            const SizedBox(
              height: 10,
            ),
            const SizedBox(
              height: 40,
              child: TextField(
                decoration: InputDecoration(
                  hintText: 'Password',
                ),
                obscureText: true,
              ),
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
                  if (Platform.isWindows) {
                    // final result =
                    //     await DesktopWebviewAuth.signIn(GoogleSignInArgs(
                    //   clientId:
                    //       '46428390551-m84hcsr41o7igqrkei2e76rbvpoiprkf.apps.googleusercontent.com',
                    //   redirectUri: 'http://localhost:8080/login/auth/google',
                    //   scope: 'email',
                    // ));
                  } else {
                    await googleSignIn.signIn();
                  }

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

void showSignInDialog(BuildContext context, GoogleSignIn googleSignIn) {
  unawaited(showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: '',
    pageBuilder: (context, animation, secondaryAnimation) => Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: SizedBox(
        height: 450,
        width: 300,
        child: _SignInInner(),
      ),
    ),
  ));
}
