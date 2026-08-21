import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';
import 'package:playchess2earn/src/features/responsible/domain/repositories/responsible_repository.dart';

class CancelResponsibleLimitRaiseUseCase {
  const CancelResponsibleLimitRaiseUseCase({required this._repository});

  final ResponsibleRepository _repository;

  Future<ResponsibleState> call({required ResponsibleLimitField field}) =>
      _repository.cancelPendingRaise(field);
}
