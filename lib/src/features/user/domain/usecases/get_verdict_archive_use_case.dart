import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

class GetVerdictArchiveUseCase {
  const GetVerdictArchiveUseCase({required this._repository});

  final TribunalRepository _repository;

  Future<TribunalArchivePage> call({DateTime? from, String? after}) =>
      _repository.getArchive(from: from, after: after);
}
