import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/features/notifications/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';

class MainIcons extends StatelessWidget {
  const MainIcons({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButtonTheme(
      data: IconButtonThemeData(
        style: context.theme.iconButtonTheme.style!.copyWith(
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          iconSize: const WidgetStatePropertyAll(16),
        ),
      ),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.search), onPressed: () {}),
          const NotificationsButton(),
          const RunningGamesButton(),
          IconButton(icon: const Icon(Icons.mail), onPressed: () {}),
        ],
      ),
    );
  }
}
