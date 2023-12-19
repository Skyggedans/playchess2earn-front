import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_signin_button/button_list.dart';
import 'package:flutter_signin_button/button_view.dart';
import 'package:playchess2earn/src/providers/providers.dart';

class SigninPage extends StatelessWidget {
  const SigninPage({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const _SignInInner();
  }
}

class SignInDialog extends StatelessWidget {
  const SignInDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return const Dialog(
      elevation: 0.0,
      child: SizedBox(
        height: 450,
        width: 300,
        child: _SignInInner(),
      ),
    );
  }
}

class _SignInInner extends ConsumerWidget {
  const _SignInInner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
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
                await ref.read(authControllerProvider.notifier).signInGoogle();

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
    );
  }
}
