// Generates config.json + lib/app_config.dart for the chosen flavor.
// Usage: dart run tool/gen_config.dart [dev|prod]
import 'dart:io';

const _dev = <String, String>{};

const _prod = <String, String>{
  'baseUrl': 'https://api.playchess2earn.com',
  'webSocketUrl': 'https://api.playchess2earn.com/ws',
  // Configure the externally reachable LiveKit websocket URL before enabling
  // production video rooms.
  'liveKitUrl': 'https://livekit.playchess2earn.com',
  'googleClientId':
      '46428390551-m84hcsr41o7igqrkei2e76rbvpoiprkf.apps.googleusercontent.com',
  'googleClientIdWeb':
      '46428390551-rkp8qmohits404noup38vhb0n1n236bt.apps.googleusercontent.com',
  'googleAuthUrl': 'https://api.playchess2earn.com/oauth2/authorization/google',
  'callbackUrlScheme': 'https://playchess2earn.com/auth',
};

const _overrides = <String, Map<String, String>>{'dev': _dev, 'prod': _prod};

Future<void> main(List<String> args) async {
  final flavor = args.isNotEmpty ? args.first : 'dev';
  final overrides = _overrides[flavor];

  if (overrides == null) {
    stderr.writeln('Unknown flavor: $flavor (expected dev or prod)');
    exit(1);
  }

  final cliArgs = <String>[
    'run',
    'dart_define',
    'generate',
    '--force',
    '--FLAVOR=$flavor',
    for (final entry in overrides.entries) '--${entry.key}=${entry.value}',
  ];

  final result = await Process.start(
    'dart',
    cliArgs,
    mode: ProcessStartMode.inheritStdio,
  );
  exit(await result.exitCode);
}
