import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_signin_button/button_list.dart';
import 'package:flutter_signin_button/button_view.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class SigninScreen extends ConsumerStatefulWidget {
  const SigninScreen({Key? key}) : super(key: key);

  @override
  ConsumerState createState() => _SigninScreenState();
}

class _SigninScreenState extends ConsumerState<SigninScreen> {
  @override
  Widget build(BuildContext context) {
    final googleSignIn = ref.watch(googleSignInProvider);

    return Scaffold(
      body: Center(
        child: SizedBox(
          height: 300,
          width: 300,
          child: Card(
            color: Theme.of(context).colorScheme.secondary,
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Sign in to your account',
                    style: TextStyle(
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(
                    height: 50,
                  ),
                  SignInButton(
                    Buttons.Email,
                    onPressed: () {},
                  ),
                  const SizedBox(
                    height: 10,
                  ),
                  SignInButton(
                    Buttons.Google,
                    onPressed: () async {
                      try {
                        final acc = await googleSignIn.signIn();
                        print(acc);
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
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Don\'t have an account?'),
                      SizedBox(
                          // width: 10,
                          ),
                      InkWell(
                        child: Padding(
                          padding: EdgeInsets.all(16.0),
                          child: Text(
                            'Sign up',
                            style: TextStyle(
                              color: Colors.blue,
                            ),
                          ),
                        ),
                        // onTap: () {},
                      )
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
