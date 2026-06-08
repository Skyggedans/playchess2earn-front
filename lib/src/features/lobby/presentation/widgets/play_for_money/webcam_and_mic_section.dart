import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/widgets/common/mini_switch.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

class WebCamAndMicSection extends HookWidget {
  const WebCamAndMicSection({
    // ignore: unused_element
    super.key,
    required this.game,
    required this.onGameUpdated,
  });

  final Game game;
  final void Function(Game) onGameUpdated;

  @override
  Widget build(BuildContext context) {
    final isEnabled = useState(true);

    return Container(
      color: context.colorSchemePrimary,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            context.t.lobby.webCamAndMicCard.title,
            style: context.titleMediumTextStyle,
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(
                child: Text(context.t.lobby.webCamAndMicCard.requirement),
              ),
              MiniSwitch(
                value: isEnabled.value,
                onChanged: (value) {
                  isEnabled.value = value;

                  onGameUpdated(game.copyWith(recordable: value));
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(context.t.lobby.webCamAndMicCard.grantAccess),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.screen_share_outlined),
              const SizedBox(width: 10),
              Text(context.t.lobby.webCamAndMicCard.screenSharing),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.mic_outlined),
              const SizedBox(width: 10),
              Text(context.t.lobby.webCamAndMicCard.mic),
            ],
          ),
          Row(
            children: [
              Icon(Icons.camera_alt_outlined),
              const SizedBox(width: 10),
              Text(context.t.lobby.webCamAndMicCard.webCam),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: context.appColors.primarySwatch.shade700,
            ),
            padding: const EdgeInsets.all(10),
            child: Text(
              context.t.lobby.webCamAndMicCard.storageComment,
              style: context.labelMediumTextStyle,
            ),
          ),
        ],
      ),
    );
  }
}
