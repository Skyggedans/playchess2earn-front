import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/foundation.dart';
import 'package:playchess2earn/src/core/speech/speech.dart';
import 'package:web/web.dart' as web;

/// The bridge for this platform: the browser's Web Speech API (EG-897).
SpeechBridge createSpeechBridge() => _WebSpeech();

class _WebSpeech implements SpeechBridge {
  web.SpeechRecognition? _recognition;

  /// Chrome and Safari still name the recogniser with a prefix; Firefox has
  /// none at all.
  JSFunction? get _recognitionConstructor {
    final unprefixed = globalContext['SpeechRecognition'];

    if (unprefixed != null && unprefixed.isA<JSFunction>()) {
      return unprefixed as JSFunction;
    }

    final prefixed = globalContext['webkitSpeechRecognition'];

    return prefixed != null && prefixed.isA<JSFunction>()
        ? prefixed as JSFunction
        : null;
  }

  @override
  bool get canListen => _recognitionConstructor != null;

  @override
  bool get canSpeak => globalContext.has('speechSynthesis');

  @override
  Future<String?> listen({
    required String lang,
    required ValueChanged<String> onHeard,
  }) {
    final constructor = _recognitionConstructor;

    if (constructor == null) return Future.value();

    _recognition?.abort();

    final recognition = constructor.callAsConstructor<web.SpeechRecognition>()
      ..lang = speechLocale(lang)
      ..interimResults = true
      ..continuous = false
      ..maxAlternatives = 1;

    final heard = Completer<String?>();
    final words = StringBuffer();
    var isDenied = false;

    _recognition = recognition;

    recognition
      ..onresult = (web.SpeechRecognitionEvent event) {
        final results = event.results;

        final text = Iterable<int>.generate(
          results.length,
        ).map((index) => results.item(index).item(0).transcript).join();

        words
          ..clear()
          ..write(text);
        onHeard(text);
      }.toJS
      ..onerror = (web.SpeechRecognitionErrorEvent event) {
        isDenied =
            event.error == 'not-allowed' ||
            event.error == 'service-not-allowed';
      }.toJS
      ..onend = (web.Event _) {
        if (identical(_recognition, recognition)) _recognition = null;

        if (heard.isCompleted) return;

        if (isDenied) {
          heard.completeError(const SpeechDeniedException());

          return;
        }

        final text = words.toString().trim();

        heard.complete(text.isEmpty ? null : text);
      }.toJS;

    recognition.start();

    return heard.future;
  }

  @override
  void stopListening() => _recognition?.stop();

  @override
  Future<void> speak(String text, {required String lang}) {
    if (!canSpeak) return Future.value();

    final synthesis = web.window.speechSynthesis;
    final done = Completer<void>();
    final locale = speechLocale(lang);

    final utterance = web.SpeechSynthesisUtterance(text)
      ..lang = locale
      ..rate = 1.0;

    final voice = _voiceFor(synthesis, locale);

    if (voice != null) utterance.voice = voice;

    void finish() {
      if (!done.isCompleted) done.complete();
    }

    utterance
      ..onend = (web.Event _) {
        finish();
      }.toJS
      ..onerror = (web.Event _) {
        finish();
      }.toJS;

    synthesis
      ..cancel()
      ..speak(utterance);

    return done.future;
  }

  @override
  void stopSpeaking() {
    if (canSpeak) web.window.speechSynthesis.cancel();
  }

  /// A voice of [locale] where the browser has one, a local one first: the
  /// default voice reads every language in the browser's own accent.
  web.SpeechSynthesisVoice? _voiceFor(
    web.SpeechSynthesis synthesis,
    String locale,
  ) {
    final language = locale.split('-').first.toLowerCase();

    final voices = synthesis
        .getVoices()
        .toDart
        .where((voice) => voice.lang.toLowerCase().startsWith(language))
        .toList();

    if (voices.isEmpty) return null;

    final exact = voices.where(
      (voice) => voice.lang.toLowerCase() == locale.toLowerCase(),
    );

    final best = exact.isEmpty ? voices : exact.toList();

    return best.firstWhere(
      (voice) => voice.localService,
      orElse: () => best.first,
    );
  }
}
