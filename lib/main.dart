import 'package:flutter/material.dart';

void main() {
  runApp(const ChessApp());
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
    );
  }
}
