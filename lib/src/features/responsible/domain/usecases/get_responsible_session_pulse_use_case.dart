import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/repositories/responsible_repository.dart';

class GetResponsibleSessionPulseUseCase {
  const GetResponsibleSessionPulseUseCase({required this._repository});

  final ResponsibleRepository _repository;

  Future<ResponsibleSessionPulse> call({required DateTime since}) =>
      _repository.sessionPulse(since);
}
