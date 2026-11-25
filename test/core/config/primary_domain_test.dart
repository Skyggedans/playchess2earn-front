import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// playinchess.com is the one primary domain; playchess2earn.com is legacy and
/// no shipped file may hand it out again — not as an API host, a link, a
/// canonical URL, a sitemap or a mailbox.
void main() {
  const legacy = 'playchess2earn.com';

  test('the app sources name no legacy host', () {
    final sources = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where(_isText)
        // Generated per machine by gen_config and gitignored.
        .where((file) => !file.path.endsWith('config.json'));

    for (final source in sources) {
      expect(
        source.readAsStringSync(),
        isNot(contains(legacy)),
        reason: source.path,
      );
    }
  });

  test('the web shell and the server config name no legacy host', () {
    final files = [
      ...Directory(
        'web',
      ).listSync(recursive: true).whereType<File>().where(_isText),
      File('nginx.conf'),
    ];

    for (final file in files) {
      expect(
        file.readAsStringSync(),
        isNot(contains(legacy)),
        reason: file.path,
      );
    }
  });

  test('the prod flavor talks to playinchess.com', () {
    // The targets' maps, apart from the generator since EG-852.
    final config = File('tool/config_targets.dart').readAsStringSync();

    expect(
      File('tool/gen_config.dart').readAsStringSync(),
      isNot(contains(legacy)),
    );
    expect(config, isNot(contains(legacy)));
    expect(config, contains("'baseUrl': 'https://api.playinchess.com'"));
    expect(
      config,
      contains("'webSocketUrl': 'https://api.playinchess.com/ws'"),
    );
    expect(config, contains("'liveKitUrl': 'wss://livekit.playinchess.com'"));
    expect(
      config,
      contains("'callbackUrlScheme': 'https://playinchess.com/auth'"),
    );
  });
}

bool _isText(File file) =>
    const ['.dart', '.html', '.js', '.json', '.txt'].any(file.path.endsWith);
