import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class GetOpenCaseCountUseCase {
  const GetOpenCaseCountUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<int> call() => _repository.getOpenCaseCount();
}
