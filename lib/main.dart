import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

void main() {
  runApp(const ProviderScope(
    child: ChessApp(),
  ));
}

class ChessApp extends StatelessWidget {
  const ChessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PlayChess2Earn',
      theme: ThemeData(
        colorScheme: const ColorScheme.dark(
            primary: Color(0xff12214f),
            secondary: Color(0xffdea259),
            background: Color(0xff121638)),
        textTheme: const TextTheme(
          titleMedium: TextStyle(
            color: Color(0xffdea259),
          ),
        ),
        useMaterial3: true,
      ),
      home: const HomePage(title: 'PlayChess2Earn Home Page'),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.title});

  final String title;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _googleSignIn = GoogleSignIn(
    clientId:
        '46428390551-rkp8qmohits404noup38vhb0n1n236bt.apps.googleusercontent.com',
    scopes: [
      'email',
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        title: Text(widget.title),
      ),
      body: const Center(
        child: SizedBox.shrink(),
      ),
      floatingActionButton: FloatingActionButton(onPressed: () async {
        try {
          final acc = await _googleSignIn.signIn();
          print(acc);
        } catch (error) {
          print(error);
        }
      }),
    );
  }
}
