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
          height: 400,
          width: 300,
          child: Card(
            color: Theme.of(context).colorScheme.secondary,
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Flex(
                direction: Axis.vertical,
                // mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'Sign in to your account',
                    style: TextStyle(
                      fontSize: 20,
                    ),
                  ),
                  const Expanded(
                    // flex: 1,
                    child: SizedBox.shrink(),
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
                  // SignInButton(
                  //   Buttons.Email,
                  //   onPressed: () {},
                  // ),
                  // const SizedBox(
                  //   height: 10,
                  // ),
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
          ),
        ),
      ),
    );
  }
}
