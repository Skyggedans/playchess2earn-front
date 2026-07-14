import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/src/core/seo/seo_head.dart'
    if (dart.library.js_interop)
    'package:playchess2earn/src/core/seo/seo_head_web.dart';
import 'package:playchess2earn/src/core/seo/seo_meta.dart';
import 'package:playchess2earn/src/core/seo/seo_meta_resolver.dart';
import 'package:playchess2earn/src/core/utils/platform.dart'
    if (dart.library.js_interop)
    'package:playchess2earn/src/core/utils/platform_web.dart';

/// Keeps the document head in sync with the active route on the web. Listens to
/// [router]'s delegate and, on every client-side navigation, resolves the
/// per-route [SeoMeta] and writes it via [sink]. Returns a disposer that
/// detaches the listener.
///
/// [sink] and [originOf] are injectable for tests; in production they default
/// to the conditional-import web writer (`applySeoMeta`) and origin
/// (`currentWebOrigin`), both inert off the web.
VoidCallback attachSeoMetaUpdates(
  GoRouter router, {
  void Function(SeoMeta meta) sink = applySeoMeta,
  String? Function() originOf = currentWebOrigin,
}) {
  final delegate = router.routerDelegate;

  void onChanged() {
    final matches = delegate.currentConfiguration;

    if (matches.isEmpty) return;

    sink(resolveSeoMeta(matches.uri, origin: originOf()));
  }

  onChanged();
  delegate.addListener(onChanged);

  return () => delegate.removeListener(onChanged);
}
