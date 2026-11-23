import 'dart:convert';

import 'package:playchess2earn/src/features/analysis/data/datasources/coach_remote_datasource.dart';
import 'package:playchess2earn/src/features/analysis/data/mappers/coach_mapper.dart';
import 'package:playchess2earn/src/features/analysis/data/models/coach_model.dart';
import 'package:playchess2earn/src/features/analysis/data/sse/server_sent_events.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/coach.dart';
import 'package:playchess2earn/src/features/analysis/domain/repositories/coach_repository.dart';

class CoachRepositoryImpl implements CoachRepository {
  CoachRepositoryImpl({required this._remoteDataSource});

  final CoachRemoteDataSource _remoteDataSource;

  /// Ends at the first `done` or `error`. A body that stops before either —
  /// a dropped connection, a proxy that cut it — ends the answer as
  /// [CoachAnswerFailure.failed], so the text shown so far is not mistaken
  /// for the whole of it.
  @override
  Stream<CoachEvent> ask(CoachQuestion question) async* {
    try {
      await for (final event in _remoteDataSource.ask(
        question.gameId,
        coachQuestionToCoachRequestModel(question),
      )) {
        final mapped = _eventOf(event);

        if (mapped == null) continue;

        yield mapped;

        if (mapped is! CoachDelta) return;
      }
    } on CoachRequestFailure catch (failure) {
      throw CoachRejected(_reasonOf(failure), message: failure.body?.message);
    } on Object {
      // Broke off mid-answer: what arrived is not the answer.
    }

    yield const CoachAnswerFailed(failure: .failed);
  }

  CoachEvent? _eventOf(ServerSentEvent event) {
    final json = jsonDecode(event.data);

    if (json is! Map<String, dynamic>) return null;

    return switch (event.event) {
      'delta' => coachDeltaModelToCoachDelta(CoachDeltaModel.fromJson(json)),
      'done' => coachDoneModelToCoachDone(CoachDoneModel.fromJson(json)),
      'error' => coachFailureModelToCoachAnswerFailed(
        CoachFailureModel.fromJson(json),
      ),
      _ => null,
    };
  }

  CoachRejectionReason _reasonOf(CoachRequestFailure failure) =>
      switch ((failure.statusCode, failure.body?.error)) {
        (400, _) => .invalid,
        (401, _) => .signedOut,
        (402, 'ANALYSIS_QUESTIONS_EXHAUSTED') => .questionsExhausted,
        (402, _) => .locked,
        (404, _) => .notFound,
        (409, 'COACH_GAME_NOT_FINISHED') => .gameNotFinished,
        (409, 'COACH_ANALYSIS_NOT_READY') => .analysisNotReady,
        (503, _) => .unavailable,
        _ => .unknown,
      };
}
