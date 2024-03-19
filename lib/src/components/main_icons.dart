import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/components.dart';

class MainIcons extends StatelessWidget {
  const MainIcons({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButtonTheme(
      data: IconButtonThemeData(
        style: context.theme.iconButtonTheme.style!.copyWith(
          overlayColor: const MaterialStatePropertyAll(Colors.transparent),
          iconSize: const MaterialStatePropertyAll(16),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
          const NotificationsButton(),
          IconButton(
            icon: const Icon(Icons.mail),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}
