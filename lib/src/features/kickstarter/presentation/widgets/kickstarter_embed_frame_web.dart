import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

final _registered = <String>{};

/// Kickstarter's card in an iframe, registered once per URL.
class KickstarterEmbedFrame extends StatelessWidget {
  const KickstarterEmbedFrame({super.key, required this.src});

  final String src;

  @override
  Widget build(BuildContext context) {
    final viewType = 'kickstarter-embed-${src.hashCode}';

    if (_registered.add(viewType)) {
      ui_web.platformViewRegistry.registerViewFactory(viewType, (int _) {
        return web.HTMLIFrameElement()
          ..src = src
          ..style.border = 'none'
          ..style.width = '100%'
          ..style.height = '100%'
          ..setAttribute('scrolling', 'no')
          ..setAttribute('loading', 'lazy');
      });
    }

    return HtmlElementView(viewType: viewType);
  }
}
