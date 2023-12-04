import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:playchess2earn/src/components/components.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class WebCamAndMicSection extends StatelessWidget {
  const WebCamAndMicSection({
    // ignore: unused_element
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.webCamAndMicCard$title,
            style: context.theme.textTheme.titleMedium,
          ),
          const SizedBox(
            height: 10,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(context.l10n.webCamAndMicCard$requirement)),
              MiniSwitch(value: false, onChanged: (value) {}),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Text(context.l10n.webCamAndMicCard$grantAccess),
          const SizedBox(
            height: 10,
          ),
          Row(
            children: [
              const Icon(Icons.screen_share_outlined),
              const SizedBox(
                width: 10,
              ),
              Text(context.l10n.webCamAndMicCard$screenSharing),
            ],
          ),
          Row(
            children: [
              Icon(MdiIcons.cameraOutline),
              const SizedBox(
                width: 10,
              ),
              Text(context.l10n.webCamAndMicCard$webCam),
            ],
          ),
          Row(
            children: [
              const Icon(Icons.mic_outlined),
              const SizedBox(
                width: 10,
              ),
              Text(context.l10n.webCamAndMicCard$mic),
            ],
          ),
          const SizedBox(
            height: 10,
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(4),
              color: context.theme.appColors.primarySwatch.shade700,
            ),
            padding: const EdgeInsets.all(10),
            child: Text(
              context.l10n.webCamAndMicCard$storageComment,
              style: context.labelMediumTextStyle,
            ),
          ),
        ],
      ),
    );
  }
}
