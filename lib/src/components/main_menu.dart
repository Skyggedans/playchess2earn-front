import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class MainMenu extends ConsumerWidget {
  const MainMenu({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 40,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: () {},
            child: Text(context.l10n.mainMenu_play),
          ),
          const SizedBox(
            width: 50,
          ),
          TextButton(
            onPressed: () {},
            child: Text(context.l10n.mainMenu_learn),
          ),
          const SizedBox(
            width: 50,
          ),
          TextButton(
            onPressed: () {},
            child: Text(context.l10n.mainMenu_watch),
          ),
          const SizedBox(
            width: 50,
          ),
          TextButton(
            onPressed: () {},
            child: Text(context.l10n.mainMenu_community),
          ),
          const SizedBox(
            width: 50,
          ),
          TextButton(
            onPressed: () {},
            child: Text(context.l10n.mainMenu_more),
          ),
        ],
      ),
    );
  }
}
