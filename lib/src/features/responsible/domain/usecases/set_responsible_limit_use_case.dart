import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';
import 'package:playchess2earn/src/features/responsible/domain/repositories/responsible_repository.dart';

class SetResponsibleLimitUseCase {
  const SetResponsibleLimitUseCase({required this._repository});

  final ResponsibleRepository _repository;

  Future<ResponsibleState> call({
    required ResponsibleLimitField field,
    required double? capUsd,
  }) => _repository.setLimit(field: field, capUsd: capUsd);
}
