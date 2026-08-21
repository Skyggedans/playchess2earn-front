import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/repositories/responsible_repository.dart';

class SetRealityCheckUseCase {
  const SetRealityCheckUseCase({required this._repository});

  final ResponsibleRepository _repository;

  Future<ResponsibleState> call({required int? minutes}) =>
      _repository.setRealityCheckMinutes(minutes);
}
