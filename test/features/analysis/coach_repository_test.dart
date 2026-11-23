import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/analysis/data/datasources/coach_remote_datasource.dart';
import 'package:playchess2earn/src/features/analysis/data/repositories/coach_repository_impl.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/coach.dart';

/// The coach endpoint in miniature: records what it was sent and answers with
/// a canned status and body, the body cut into [chunks] as a slow server
/// writes it.
class _CoachServer implements HttpClientAdapter {
  _CoachServer({
    this.statusCode = 200,
    this.contentType = 'text/event-stream',
    required this.chunks,
  });

  final int statusCode;
  final String contentType;
  final List<String> chunks;

  RequestOptions? request;
  String? body;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    body = requestStream == null
        ? null
        : utf8.decode(
            await requestStream.fold<List<int>>(
              [],
              (bytes, chunk) => bytes..addAll(chunk),
            ),
          );

    return ResponseBody(
      Stream.fromIterable(
        chunks.map((chunk) => Uint8List.fromList(utf8.encode(chunk))),
      ),
      statusCode,
      headers: {
        Headers.contentTypeHeader: [contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

CoachRepositoryImpl _repository(_CoachServer server) {
  final dio = Dio()..httpClientAdapter = server;

  return CoachRepositoryImpl(
    remoteDataSource: CoachRemoteDataSource(dio, baseUrl: 'http://api.test'),
  );
}

const _question = CoachQuestion(
  gameId: 'g1',
  round: 2,
  lang: 'en',
  question: 'Where did I lose?',
  history: [
    CoachTurn(role: .user, text: 'Was 9. Qg4+ good?'),
    CoachTurn(role: .assistant, text: 'It was the best move.'),
  ],
);

Future<Object> _rejectionOf(_CoachServer server) async {
  try {
    await _repository(server).ask(_question).toList();
  } on Object catch (error) {
    return error;
  }

  fail('the question was not turned down');
}

/// `POST /game/{gameId}/coach`: the question goes out with the conversation
/// before it, and the answer comes back as a stream of events (EG-795).
void main() {
  test('the question, the round, the language and the conversation so far '
      'are posted to the game, asking for an event stream', () async {
    final server = _CoachServer(chunks: ['event: done\ndata: {}\n\n']);

    await _repository(server).ask(_question).toList();

    expect(server.request?.method, 'POST');
    expect(server.request?.uri.toString(), 'http://api.test/game/g1/coach');
    expect(
      server.request?.headers['accept'] ?? server.request?.headers['Accept'],
      'text/event-stream, application/json',
    );
    expect(server.request?.responseType, ResponseType.stream);
    expect(jsonDecode(server.body!), {
      'round': 2,
      'lang': 'en',
      'question': 'Where did I lose?',
      'history': [
        {'role': 'user', 'text': 'Was 9. Qg4+ good?'},
        {'role': 'assistant', 'text': 'It was the best move.'},
      ],
    });
  });

  test('a question about one move carries its ply', () async {
    final server = _CoachServer(chunks: ['event: done\ndata: {}\n\n']);

    await _repository(server)
        .ask(
          const CoachQuestion(
            gameId: 'g1',
            round: 1,
            ply: 7,
            question: 'Why is this a mistake?',
          ),
        )
        .toList();

    expect(jsonDecode(server.body!), {
      'round': 1,
      'ply': 7,
      'question': 'Why is this a mistake?',
      'history': <Object>[],
    });
  });

  test('no round and no language are left out of the body, not sent as '
      'null', () async {
    final server = _CoachServer(chunks: ['event: done\ndata: {}\n\n']);

    await _repository(
      server,
    ).ask(const CoachQuestion(gameId: 'g1', question: 'Why?')).toList();

    expect(jsonDecode(server.body!), {
      'question': 'Why?',
      'history': <Object>[],
    });
  });

  test('deltas arrive as they are written, split across chunks anywhere, '
      'and done ends the answer with the free questions left', () async {
    final server = _CoachServer(
      chunks: [
        'event: delta\ndata: {"te',
        'xt":"Kxd7 "}\n\nevent: delta\n',
        'data: {"text":"was the blunder."}\n',
        '\nevent: done\ndata: {"remainingFreeQuestions":1}\n\n',
        'event: delta\ndata: {"text":"never read"}\n\n',
      ],
    );

    expect(await _repository(server).ask(_question).toList(), const [
      CoachDelta(text: 'Kxd7 '),
      CoachDelta(text: 'was the blunder.'),
      CoachDone(remainingFreeQuestions: 1),
    ]);
  });

  test('an error event ends the answer as refused or failed, with what is '
      'left of the free questions', () async {
    final refused = _CoachServer(
      chunks: [
        'event: delta\ndata: {"text":"Sure"}\n\n',
        'event: error\ndata: {"error":"COACH_REFUSED","message":"Off topic",'
            '"remainingFreeQuestions":2}\n\n',
      ],
    );

    final failed = _CoachServer(
      chunks: [
        'event: error\ndata: {"error":"COACH_FAILED","message":"x",'
            '"remainingFreeQuestions":1}\n\n',
      ],
    );

    expect(await _repository(refused).ask(_question).toList(), const [
      CoachDelta(text: 'Sure'),
      CoachAnswerFailed(
        failure: .refused,
        message: 'Off topic',
        remainingFreeQuestions: 2,
      ),
    ]);
    expect(await _repository(failed).ask(_question).toList(), const [
      CoachAnswerFailed(
        failure: .failed,
        message: 'x',
        remainingFreeQuestions: 1,
      ),
    ]);
  });

  test('a body that stops before done or error ends the answer as '
      'failed', () async {
    final server = _CoachServer(
      chunks: ['event: delta\ndata: {"text":"Half an ans"}\n\n'],
    );

    expect(await _repository(server).ask(_question).toList(), const [
      CoachDelta(text: 'Half an ans'),
      CoachAnswerFailed(failure: .failed),
    ]);
  });

  test('each refusal before the stream is told apart by its status and '
      'error code', () async {
    Future<CoachRejectionReason?> reasonOf(int status, [String? error]) async {
      final rejection = await _rejectionOf(
        _CoachServer(
          statusCode: status,
          contentType: 'application/json',
          chunks: [
            jsonEncode({
              'code': status,
              'message': 'No',
              'fieldErrors': <Object>[],
              'error': ?error,
            }),
          ],
        ),
      );

      return rejection is CoachRejected ? rejection.reason : null;
    }

    expect(await reasonOf(400), CoachRejectionReason.invalid);
    expect(await reasonOf(401), CoachRejectionReason.signedOut);
    expect(await reasonOf(402, 'ANALYSIS_LOCKED'), CoachRejectionReason.locked);
    expect(
      await reasonOf(402, 'ANALYSIS_QUESTIONS_EXHAUSTED'),
      CoachRejectionReason.questionsExhausted,
    );
    expect(await reasonOf(404), CoachRejectionReason.notFound);
    expect(
      await reasonOf(409, 'COACH_GAME_NOT_FINISHED'),
      CoachRejectionReason.gameNotFinished,
    );
    expect(
      await reasonOf(409, 'COACH_ANALYSIS_NOT_READY'),
      CoachRejectionReason.analysisNotReady,
    );
    expect(
      await reasonOf(503, 'COACH_UNAVAILABLE'),
      CoachRejectionReason.unavailable,
    );
    expect(await reasonOf(500), CoachRejectionReason.unknown);
  });

  test('the server\'s message travels with the refusal', () async {
    final rejection = await _rejectionOf(
      _CoachServer(
        statusCode: 402,
        contentType: 'application/json',
        chunks: [
          '{"error":"ANALYSIS_LOCKED","message":"Come back'
              ' tomorrow"}',
        ],
      ),
    );

    expect(rejection, isA<CoachRejected>());
    expect((rejection as CoachRejected).message, 'Come back tomorrow');
  });
}
