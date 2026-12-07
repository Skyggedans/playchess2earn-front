import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';

/// A page whose code arrives only when it is opened (EG-880).
///
/// The web build ships every screen in one `main.dart.js`, so the admin,
/// the Kickstarter pages and the reading pages were downloaded by every
/// visitor before the first frame. Imported `deferred as`, they become their
/// own part files: [_load] fetches the part, then [_builder] draws the page.
/// Off the web, and in tests, the load completes at once.
class DeferredPage extends HookWidget {
  const DeferredPage({super.key, required this._load, required this._builder});

  final Future<void> Function() _load;
  final Widget Function() _builder;

  @override
  Widget build(BuildContext context) {
    // Only dart2js splits the code. Elsewhere the parts are loaded once at
    // start-up by [preloadDeferredPages], so the page is drawn at once — a
    // load resolving outside a test's fake clock would only hold a spinner.
    if (!kIsWeb) return _builder();

    return _WebDeferredPage(load: _load, builder: _builder);
  }
}

class _WebDeferredPage extends HookWidget {
  const _WebDeferredPage({required this.load, required this.builder});

  final Future<void> Function() load;
  final Widget Function() builder;

  @override
  Widget build(BuildContext context) {
    final attempt = useState(0);
    final future = useMemoized(load, [attempt.value]);
    final snapshot = useFuture(future);

    if (snapshot.connectionState == .done && !snapshot.hasError) {
      return builder();
    }

    if (snapshot.hasError) {
      return ColoredBox(
        color: Palette.navy1,
        child: Center(
          child: PfError(
            'This page could not be loaded. Check the connection and try again.',
            onRetry: () => attempt.value++,
          ),
        ),
      );
    }

    return const ColoredBox(
      color: Palette.navy1,
      child: Center(child: PfSpinner()),
    );
  }
}
