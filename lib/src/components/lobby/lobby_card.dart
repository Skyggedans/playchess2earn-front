import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/lobby/lobby.dart';
import 'package:playchess2earn/src/utils/context_extension.dart';

class LobbyCard extends StatefulWidget {
  const LobbyCard({super.key});

  @override
  State<LobbyCard> createState() => _LobbyCardState();
}

class _LobbyCardState extends State<LobbyCard> {
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 600,
      width: 100,
      child: Card(
        color: context.appColors.backgroundSwatch.shade600,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Title(),
            Divider(),
            LobbyGrid(),
          ],
        ),
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title({
    // ignore: unused_element
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: DefaultTextStyle(
        style: context.titleMediumTextStyle!,
        child: Text(context.l10n.lobby_title),
      ),
    );
  }
}
