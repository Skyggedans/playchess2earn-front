import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_grid.dart';

class LobbyCard extends StatefulWidget {
  const LobbyCard({super.key});

  @override
  State<LobbyCard> createState() => _LobbyCardState();
}

class _LobbyCardState extends State<LobbyCard> {
  @override
  Widget build(BuildContext context) {
    return Card(
      color: context.appColors.backgroundSwatch.shade600,
      child: const Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [_Title(), LobbyGrid()],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: DefaultTextStyle(
        style: context.titleMediumTextStyle!,
        child: Text(context.t.lobby.title),
      ),
    );
  }
}
