import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

final _registered = <String>{};

/// YouTube's player in an iframe, registered once per URL. Built only after
/// the visitor taps the poster, so the page makes no request to YouTube's
/// player before that.
class FairPlayVideoFrame extends StatelessWidget {
  const FairPlayVideoFrame({super.key, required this.src});

  final String src;

  @override
  Widget build(BuildContext context) {
    final viewType = 'fair-play-video-${src.hashCode}';

    if (_registered.add(viewType)) {
      ui_web.platformViewRegistry.registerViewFactory(viewType, (int _) {
        return web.HTMLIFrameElement()
          ..src = src
          ..title = 'YouTube video player'
          ..style.border = 'none'
          ..style.width = '100%'
          ..style.height = '100%'
          ..setAttribute(
            'allow',
            'autoplay; encrypted-media; picture-in-picture; fullscreen',
          )
          ..setAttribute('allowfullscreen', '')
          ..setAttribute('referrerpolicy', 'strict-origin-when-cross-origin');
      });
    }

    return HtmlElementView(viewType: viewType);
  }
}
