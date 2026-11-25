// The build targets tool/gen_config.dart knows, apart from the generator so a
// test can read them.

/// One build target: the app flavor it compiles as, and the dart-defines it
/// bakes in.
class ConfigTarget {
  const ConfigTarget({required this.flavor, required this.defines});

  /// `dev` or `prod`: the `Flavor` of the tracked lib/app_config.dart.
  final String flavor;

  final Map<String, String> defines;
}

const _prod = <String, String>{
  'baseUrl': 'https://api.playinchess.com',
  'webSocketUrl': 'https://api.playinchess.com/ws',
  // Configure the externally reachable LiveKit websocket URL before enabling
  // production video rooms.
  'liveKitUrl': 'wss://livekit.playinchess.com',
  'googleClientId':
      '46428390551-m84hcsr41o7igqrkei2e76rbvpoiprkf.apps.googleusercontent.com',
  'googleClientIdWeb':
      '46428390551-rkp8qmohits404noup38vhb0n1n236bt.apps.googleusercontent.com',
  'googleAuthUrl': 'https://api.playinchess.com/oauth2/authorization/google',
  'callbackUrlScheme': 'https://playinchess.com/auth',
};

/// The test-money site (EG-852): the real site's build against
/// test-api.playinchess.com. Same Google client (the test redirect is added to
/// it); the real SFU, which the test backend's tokens cannot open, since the
/// test site has no video of its own.
// Not const: a const map refuses the keys it overrides from _prod.
final _test = <String, String>{
  ..._prod,
  'baseUrl': 'https://test-api.playinchess.com',
  'webSocketUrl': 'https://test-api.playinchess.com/ws',
  'googleAuthUrl':
      'https://test-api.playinchess.com/oauth2/authorization/google',
  'callbackUrlScheme': 'https://test.playinchess.com/auth',
};

final configTargets = <String, ConfigTarget>{
  'dev': const ConfigTarget(flavor: 'dev', defines: {}),
  'prod': const ConfigTarget(flavor: 'prod', defines: _prod),
  'test': ConfigTarget(flavor: 'prod', defines: _test),
};
