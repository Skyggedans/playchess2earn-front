import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:playchess2earn/src/components/common/common.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/utils/utils.dart';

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.webCamAndMicCard_title,
            style: context.titleMediumTextStyle,
          ),
          const SizedBox(
            height: 10,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(context.l10n.webCamAndMicCard_requirement)),
              MiniSwitch(
                value: isEnabled.value,
                onChanged: (value) {
                  isEnabled.value = value;

                  onGameUpdated(game.copyWith(
                    recordable: value,
                  ));
                },
              ),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Text(context.l10n.webCamAndMicCard_grantAccess),
          const SizedBox(
            height: 10,
          ),
          Row(
            children: [
              const Icon(Icons.screen_share_outlined),
              const SizedBox(
                width: 10,
              ),
              Text(context.l10n.webCamAndMicCard_screenSharing),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.mic_outlined),
              const SizedBox(
                width: 10,
              ),
              Text(context.l10n.webCamAndMicCard_mic),
            ],
          ),
          Row(
            children: [
              Icon(MdiIcons.cameraOutline),
              const SizedBox(
                width: 10,
              ),
              Text(context.l10n.webCamAndMicCard_webCam),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: context.appColors.primarySwatch.shade700,
            ),
            padding: const EdgeInsets.all(10),
            child: Text(
              context.l10n.webCamAndMicCard_storageComment,
              style: context.labelMediumTextStyle,
            ),
          ),
        ],
      ),
    );
  }
}
