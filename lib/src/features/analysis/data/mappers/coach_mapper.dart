import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/analysis/data/models/coach_model.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/coach.dart';

import 'coach_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<CoachQuestion, CoachRequestModel>(),
  MapType<CoachTurn, CoachTurnModel>(),
  MapType<CoachDeltaModel, CoachDelta>(),
  MapType<CoachDoneModel, CoachDone>(),
  MapType<CoachFailureModel, CoachAnswerFailed>(
    fields: [Field('failure', from: 'error')],
  ),
], converters: _coachConverters)
class CoachMapper extends $CoachMapper {}

const _coachConverters = [
  TypeConverter<CoachRole, CoachTurnModelRole>(coachRoleToCoachTurnModelRole),
  TypeConverter<CoachFailureModelCode, CoachAnswerFailure>(
    coachFailureModelCodeToCoachAnswerFailure,
  ),
];

CoachTurnModelRole coachRoleToCoachTurnModelRole(CoachRole source) =>
    switch (source) {
      .user => .user,
      .assistant => .assistant,
    };

CoachAnswerFailure coachFailureModelCodeToCoachAnswerFailure(
  CoachFailureModelCode source,
) => switch (source) {
  .COACH_REFUSED => .refused,
  .COACH_FAILED => .failed,
};

CoachRequestModel coachQuestionToCoachRequestModel(CoachQuestion source) =>
    CoachMapper().convert<CoachQuestion, CoachRequestModel>(source);

CoachDelta coachDeltaModelToCoachDelta(CoachDeltaModel source) =>
    CoachMapper().convert<CoachDeltaModel, CoachDelta>(source);

CoachDone coachDoneModelToCoachDone(CoachDoneModel source) =>
    CoachMapper().convert<CoachDoneModel, CoachDone>(source);

CoachAnswerFailed coachFailureModelToCoachAnswerFailed(
  CoachFailureModel source,
) => CoachMapper().convert<CoachFailureModel, CoachAnswerFailed>(source);
