import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';

/// What to do about either fault, said once so both messages carry it: the
/// console line `main()` logs is often the only place anybody reads it.
const _remedy =
    'Build with --dart-define-from-file=config.json. Copying config.json next '
    'to index.html does not help — the values are compiled in, and nothing '
    'reads the file at runtime.';

/// What makes this build unable to reach a backend, or null when it can.
///
/// `AppConfig.baseurl` is a compile-time `String.fromEnvironment`, so a build
/// made without `--dart-define-from-file=config.json` bakes in an **empty
/// string** (EG-369). Every API call then becomes a relative URL aimed at the
/// page's own origin, which for a web build is the static server in front of
/// the bundle — and that answers with `index.html`, not with an API.
///
/// A host with no scheme (`localhost:8080`) is the same mistake one typo
/// later: `Uri.parse` resolves it against the page exactly as an empty string
/// does, so it fails here rather than as a symptom somewhere further in.
///
/// Checked at the top of `main()` and nowhere else: `createAppContainer` and
/// `buildApp` must stay usable from a widget test, which runs with no
/// `--dart-define` at all.
String? configurationFault({required String baseUrl}) {
  final value = baseUrl.trim();

  if (value.isEmpty) {
    return 'The server base URL (baseUrl) is empty, so every API call would '
        'be sent to this page instead of the backend. $_remedy';
  }

  final uri = Uri.tryParse(value);

  if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
    return 'The server base URL (baseUrl) is "$baseUrl", which is not an '
        'absolute URL, so every API call would be resolved against this page '
        'instead of the backend. $_remedy';
  }

  return null;
}

/// Shown instead of the app when [configurationFault] found one.
///
/// The point is to be loud at the moment the build is opened. Booting the app
/// anyway is what made EG-369 so quiet: an app that cannot reach anything
/// looks like an app on a slow network, and the lobby's spinner says the same
/// thing whether the backend is far away or unreachable in principle.
///
/// Deliberately self-contained — no provider scope, no theme, no
/// translations. Everything it could lean on belongs to the app it is
/// refusing to start, and its reader is whoever made the build, not a player.
class ConfigurationErrorApp extends StatelessWidget {
  const ConfigurationErrorApp({super.key, required this.fault});

  /// The sentence [configurationFault] returned.
  final String fault;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PlayChess2Earn',
      home: Scaffold(
        backgroundColor: Palette.navy1,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .start,
                  children: [
                    const Text(
                      'This build is misconfigured',
                      style: TextStyle(
                        color: Palette.yellow,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      fault,
                      style: const TextStyle(
                        color: Palette.ink,
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'The app was not started: it could not reach anything, '
                      'and starting it would only have looked slow.',
                      style: TextStyle(
                        color: Palette.inkDim,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
