import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class GetOpenCasesUseCase {
  const GetOpenCasesUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<List<TribunalCase>> call() => _repository.getOpenCases();
}
