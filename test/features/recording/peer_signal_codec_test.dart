import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/recording/application/peer_signal_codec.dart';

void main() {
  test('a mute travels as mutedYou and comes back the same', () {
    expect(
      decodePeerSignal(encodeMutedYou(isMuted: true)),
      const MutedYouSignal(isMuted: true),
    );
    expect(
      decodePeerSignal(encodeMutedYou(isMuted: false)),
      const MutedYouSignal(isMuted: false),
    );
  });

  test('a hello asks the other side where things stand', () {
    // A player who (re)joins sends it once their own connection is up: a
    // state sent the moment the server admits them can arrive before they
    // can receive anything, and is lost.
    expect(decodePeerSignal(encodeHello()), const HelloSignal());
  });

  test('anything else is not a signal', () {
    expect(decodePeerSignal(utf8.encode('not json')), isNull);
    expect(decodePeerSignal(utf8.encode('{"mutedYou":"yes"}')), isNull);
    expect(decodePeerSignal(utf8.encode('[1,2]')), isNull);
    expect(decodePeerSignal(const [0xff, 0xfe]), isNull);
  });
}
