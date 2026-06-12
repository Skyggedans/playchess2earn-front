import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';

class MainMenu extends ConsumerWidget {
  const MainMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 40,
      child: Row(
        mainAxisSize: .min,
        children: [
          TextButton(
            onPressed: () {},
            child: Text(context.t.shell.mainMenu.play),
          ),
          const SizedBox(width: 50),
          TextButton(
            onPressed: () {},
            child: Text(context.t.shell.mainMenu.learn),
          ),
          const SizedBox(width: 50),
          TextButton(
            onPressed: () {},
            child: Text(context.t.shell.mainMenu.watch),
          ),
          const SizedBox(width: 50),
          TextButton(
            onPressed: () {},
            child: Text(context.t.shell.mainMenu.community),
          ),
          const SizedBox(width: 50),
          TextButton(
            onPressed: () {},
            child: Text(context.t.shell.mainMenu.more),
          ),
        ],
      ),
    );
  }
}
