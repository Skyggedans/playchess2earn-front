import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/repositories/responsible_repository.dart';

class RequestResponsibleReopenUseCase {
  const RequestResponsibleReopenUseCase({required this._repository});

  final ResponsibleRepository _repository;

  Future<ResponsibleState> call() => _repository.requestReopen();
}
