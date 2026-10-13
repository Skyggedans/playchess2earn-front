import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/recording/application/peer_voice.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/voice_note.dart';

import 'support/fake_peer_signal_channel.dart';

const _gameId = 'g1';
const _peer = 'qwerty56';

final _t = AppLocale.en.buildSync().recording.voice;

Future<ProviderContainer> _pump(
  WidgetTester tester,
  FakePeerSignalChannel channel,
) async {
  final container = ProviderContainer(
    overrides: [
      peerSignalChannelProvider(_gameId, _peer).overrideWithValue(channel),
    ],
  );

  addTearDown(container.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            body: VoiceNote(gameId: _gameId, peerNickname: _peer),
          ),
        ),
      ),
    ),
  );

  return container;
}

void main() {
  testWidgets('nothing to say while both can hear each other', (tester) async {
    await _pump(tester, FakePeerSignalChannel());

    expect(find.text(_t.youMuted(nickname: _peer)), findsNothing);
    expect(find.text(_t.mutedYou(nickname: _peer)), findsNothing);
  });

  testWidgets('a player who muted the opponent can unmute from the pill', (
    tester,
  ) async {
    final container = await _pump(tester, FakePeerSignalChannel());

    container.read(mutedPlayersProvider(_gameId).notifier).toggle(_peer);
    await tester.pump();

    expect(find.text(_t.youMuted(nickname: _peer)), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.gameUnmuteOpponent));
    await tester.pump();

    expect(container.read(mutedPlayersProvider(_gameId)), isEmpty);
    expect(find.text(_t.youMuted(nickname: _peer)), findsNothing);
  });

  testWidgets('a player the opponent muted is told so', (tester) async {
    final channel = FakePeerSignalChannel();

    await _pump(tester, channel);
    channel.peerSays(isMuted: true);
    await tester.pump();

    expect(find.text(_t.mutedYou(nickname: _peer)), findsOneWidget);
  });
}
