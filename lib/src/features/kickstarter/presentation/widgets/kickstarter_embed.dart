import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/widgets/kickstarter_embed_frame.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/features/kickstarter/presentation/widgets/kickstarter_embed_frame_web.dart';

/// Kickstarter's own project card (EG-876), embedded once the admin switches
/// it on: `{campaign URL}/widget/card.html`, the iframe Kickstarter offers on a
/// live project's share menu. Off by default until it has been checked on
/// the real campaign; nothing off the web.
class KickstarterEmbed extends StatelessWidget {
  const KickstarterEmbed({super.key, required this.campaignUrl});

  final String campaignUrl;

  @override
  Widget build(BuildContext context) {
    final base = campaignUrl.split('?').first.replaceAll(RegExp(r'/+$'), '');

    return Center(
      child: SizedBox(
        width: 360,
        height: 480,
        child: KickstarterEmbedFrame(src: '$base/widget/card.html?v=2'),
      ),
    );
  }
}
