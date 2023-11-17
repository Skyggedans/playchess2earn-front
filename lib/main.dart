import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/screens/signin_screen.dart';

void main() {
  runApp(const ProviderScope(
    child: ChessApp(),
  ));
}

class ChessApp extends ConsumerWidget {
  const ChessApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(currentUserProvider);

    return MaterialApp(
      title: 'PlayChess2Earn',
      theme: ThemeData(
        colorScheme: const ColorScheme.dark(
            primary: Color(0xff12214f),
            secondary: Color(0xffdea259),
            background: Color(0xff121638)),
        textSelectionTheme: const TextSelectionThemeData(
          cursorColor: Colors.white,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(
            borderSide: BorderSide(
              width: 2,
            ),
          ),
          contentPadding: EdgeInsets.all(10),
        ),
        textTheme: const TextTheme(
          titleMedium: TextStyle(
            color: Color(0xffdea259),
          ),
        ),
        useMaterial3: true,
      ),
      home: const HomePage(title: 'PlayChess2Earn Home Page'),
      // home: switch (currentUser) {
      //   AsyncData(:final value) => value != null
      //       ? const HomePage(title: 'PlayChess2Earn Home Page')
      //       : const SigninScreen(),
      //   _ => const SizedBox.shrink(),
      // },
    );
  }
}

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key, required this.title});

  final String title;

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        title: Text(widget.title),
        toolbarHeight: 40,
        actions: [
          _LoggedInUserButton(),
          const SizedBox(
            width: 10,
          ),
        ],
      ),
      body: const Center(
        child: SizedBox.shrink(),
      ),
    );
  }
}

class _LoggedInUserButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final googleSignIn = ref.watch(googleSignInProvider);
    final currentUser = ref.watch(currentUserProvider);

    return switch (currentUser) {
      AsyncData(:final value) => value != null
          ? InkWell(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ClipOval(
                    child: SizedBox(
                      height: 30,
                      width: 30,
                      child: value.photoUrl != null
                          ? Image.network(value.photoUrl!)
                          : const Icon(Icons.person),
                    ),
                  ),
                  const SizedBox(
                    width: 10,
                  ),
                  Text(
                    value?.displayName ?? '',
                    style: const TextStyle(
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
              onTap: () => _showPopup(context, googleSignIn),
            )
          : InkWell(
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.login),
                  SizedBox(
                    width: 10,
                  ),
                  Text(
                    'Sign in',
                    style: TextStyle(
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
              onTap: () => showSignInDialog(context, googleSignIn),
            ),
      _ => const SizedBox.shrink(),
    };
  }

  void _showPopup(BuildContext context, GoogleSignIn googleSignIn) async {
    final renderBox = context.findRenderObject() as RenderBox;
    final offset = renderBox.localToGlobal(Offset.zero);
    final left = offset.dx;
    final top = offset.dy + renderBox.size.height;
    final right = left + renderBox.size.width;

    await showMenu<int>(
      color: Theme.of(context).colorScheme.secondary,
      context: context,
      shape: const BeveledRectangleBorder(),
      position: RelativeRect.fromLTRB(
        left,
        top,
        right,
        0.0,
      ),
      items: [
        PopupMenuItem<int>(
          value: 0,
          height: 20,
          child: const Row(
            children: [
              Icon(
                Icons.logout,
                size: 20,
              ),
              SizedBox(
                width: 10,
              ),
              Text('Sign out'),
            ],
          ),
          onTap: () => unawaited(googleSignIn.signOut()),
        ),
      ],
    );
  }
}
