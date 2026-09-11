import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/features/messages/integration/widgets.dart';
import 'package:playchess2earn/src/features/notifications/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';

/// Notifications, messages and running games — the app bar's icon row.
///
/// Drawn at one size: above the phone rung there is room for it as the mockup
/// draws it, and at or below that rung it is not in the bar at all — its three
/// destinations fold into the drawer (`MainScaffold`), because a burger, the
/// mark, the balance pill, three icons and the avatar do not fit a phone's
/// header whatever the paddings.
class MainIcons extends StatelessWidget {
  const MainIcons({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButtonTheme(
      data: IconButtonThemeData(
        style: context.theme.iconButtonTheme.style!.copyWith(
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          iconSize: const WidgetStatePropertyAll(19),
          padding: const WidgetStatePropertyAll(EdgeInsets.all(8)),
          minimumSize: const WidgetStatePropertyAll(Size.square(40)),
        ),
      ),
      child: const Row(
        children: [
          NotificationsButton(),
          MessagesButton(),
          RunningGamesButton(),
        ],
      ),
    );
  }
}
