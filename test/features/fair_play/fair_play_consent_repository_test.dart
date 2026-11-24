import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/fair_play/data/api/fair_play_consent_api.dart';
import 'package:playchess2earn/src/features/fair_play/data/repositories/fair_play_consent_repository_impl.dart';
import 'package:playchess2earn/src/features/fair_play/domain/entities/fair_play_consent.dart';

/// The consent record as the server answers every one of the three calls.
Map<String, dynamic> _record({Map<String, dynamic>? proctoring}) => {
  'currentVersion': 1,
  'proctoring': proctoring,
  'arena': null,
};

/// One request as it left: method, path and the JSON body, if any.
typedef _Sent = ({String method, String path, Object? body});

/// Answers every request with [response] and records what was sent — the
/// bytes on the wire, since retrofit hands Dio the model and the transformer
/// encodes it on the way out.
class _Wire implements HttpClientAdapter {
  _Wire(this.response);

  final Map<String, dynamic> response;

  final sent = <Future<_Sent>>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final body = requestStream == null
        ? Future<String>.value('')
        : requestStream.expand((chunk) => chunk).toList().then(utf8.decode);

    sent.add(
      body.then(
        (text) => (
          method: options.method,
          path: options.uri.path,
          body: text.isEmpty ? null : jsonDecode(text),
        ),
      ),
    );

    return ResponseBody.fromString(
      jsonEncode(response),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

FairPlayConsentRepositoryImpl _repository(_Wire wire) {
  final dio = Dio(
    BaseOptions(
      baseUrl: 'http://test',
      headers: {HttpHeaders.contentTypeHeader: 'application/json'},
    ),
  )..httpClientAdapter = wire;

  return FairPlayConsentRepositoryImpl(
    api: FairPlayConsentApi(dio, baseUrl: 'http://test'),
  );
}

void main() {
  test('reads the player’s own record, with no grant as null', () async {
    final wire = _Wire(_record());

    final consent = await _repository(wire).getMine();
    final sent = await wire.sent.single;

    expect(sent.method, 'GET');
    expect(sent.path, '/fair-play/consent/@me');
    expect(consent.currentVersion, 1);
    expect(consent.proctoring, isNull);
    expect(consent.arena, isNull);
    expect(consent.hasCurrentProctoring, isFalse);
  });

  test('a grant reads its version and the moment it was given', () async {
    final wire = _Wire(
      _record(proctoring: {'version': 1, 'grantedAt': 1795510800000}),
    );

    final consent = await _repository(wire).getMine();

    expect(consent.proctoring?.version, 1);
    expect(
      consent.proctoring?.grantedAt,
      DateTime.fromMillisecondsSinceEpoch(1795510800000),
    );
    expect(consent.hasCurrentProctoring, isTrue);
  });

  test('a grant of an earlier version is not consent to the current one', () {
    // Paid sessions are refused without the current version, so a player who
    // agreed to an older text has to be asked again.
    final consent = FairPlayConsent(
      currentVersion: 2,
      proctoring: FairPlayGrant(version: 1, grantedAt: DateTime(2026, 11, 24)),
    );

    expect(consent.hasCurrentProctoring, isFalse);
  });

  test('giving consent names the scope and the version agreed to', () async {
    final wire = _Wire(
      _record(proctoring: {'version': 1, 'grantedAt': 1795510800000}),
    );

    final consent = await _repository(
      wire,
    ).grant(scope: .proctoring, version: 1);
    final sent = await wire.sent.single;

    expect(sent.method, 'POST');
    expect(sent.path, '/fair-play/consent');
    expect(sent.body, {'scope': 'PROCTORING', 'version': 1});
    expect(consent.hasCurrentProctoring, isTrue);
  });

  test('withdrawing deletes the scope by name', () async {
    final wire = _Wire(_record());

    final consent = await _repository(wire).withdraw(.proctoring);
    final sent = await wire.sent.single;

    expect(sent.method, 'DELETE');
    expect(sent.path, '/fair-play/consent/PROCTORING');
    expect(consent.proctoring, isNull);
  });
}
