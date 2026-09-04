import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/features/messages/integration/widgets.dart';
import 'package:playchess2earn/src/features/notifications/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';

/// Notifications, messages and running games.
///
/// [_isCompact] shrinks the glyphs and their boxes rather than dropping the row:
/// the mockup keeps all three at every width and only hides the *search* icon on
/// a phone.
class MainIcons extends StatelessWidget {
  const MainIcons({super.key, this._isCompact = false});

  final bool _isCompact;

  @override
  Widget build(BuildContext context) {
    return IconButtonTheme(
      data: IconButtonThemeData(
        style: context.theme.iconButtonTheme.style!.copyWith(
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          iconSize: WidgetStatePropertyAll(_isCompact ? 17 : 19),
          padding: WidgetStatePropertyAll(EdgeInsets.all(_isCompact ? 6 : 8)),
          minimumSize: WidgetStatePropertyAll(
            Size.square(_isCompact ? 34 : 40),
          ),
        ),
      ),
      child: Row(
        children: [
          const NotificationsButton(),
          const MessagesButton(),
          const RunningGamesButton(),
        ],
      ),
    );
  }
}
