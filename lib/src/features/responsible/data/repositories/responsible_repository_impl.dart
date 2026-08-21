import 'package:playchess2earn/src/features/responsible/data/api/responsible_api.dart';
import 'package:playchess2earn/src/features/responsible/data/mappers/responsible_enum_converters.dart';
import 'package:playchess2earn/src/features/responsible/data/mappers/responsible_mapper.dart';
import 'package:playchess2earn/src/features/responsible/data/models/responsible.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';
import 'package:playchess2earn/src/features/responsible/domain/repositories/responsible_repository.dart';

class ResponsibleRepositoryImpl implements ResponsibleRepository {
  const ResponsibleRepositoryImpl({required this._api});

  final ResponsibleApi _api;

  @override
  Future<ResponsibleState> state() async =>
      responsibleStatusModelToState(await _api.status());

  @override
  Future<ResponsibleState> setLimit({
    required ResponsibleLimitField field,
    required double? capUsd,
  }) async => responsibleStatusModelToState(
    await _api.updateLimit(
      request: ResponsibleLimitUpdateRequest(
        field: field.wireName,
        capUsd: capUsd,
      ),
    ),
  );

  @override
  Future<ResponsibleState> cancelPendingRaise(
    ResponsibleLimitField field,
  ) async => responsibleStatusModelToState(
    await _api.cancelPendingRaise(field: field.wireName),
  );

  @override
  Future<ResponsibleState> setRealityCheckMinutes(int? minutes) async =>
      responsibleStatusModelToState(
        await _api.setRealityCheck(
          request: ResponsibleRealityCheckRequest(minutes: minutes),
        ),
      );

  @override
  Future<ResponsibleState> startBreak({
    required ResponsibleBreakKind kind,
    int? days,
    int? months,
  }) async => responsibleStatusModelToState(
    await _api.startBreak(
      request: ResponsibleBreakCreateRequest(
        kind: kind.wireName,
        days: days,
        months: months,
      ),
    ),
  );

  @override
  Future<ResponsibleState> requestReopen() async =>
      responsibleStatusModelToState(await _api.requestReopen());

  @override
  Future<ResponsibleSessionPulse> sessionPulse(DateTime since) async =>
      responsibleSessionPulseModelToEntity(
        await _api.sessionPulse(since: since.millisecondsSinceEpoch),
      );
}
