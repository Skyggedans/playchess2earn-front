import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_enums.dart';
import 'package:playchess2earn/src/features/responsible/domain/repositories/responsible_repository.dart';

class StartResponsibleBreakUseCase {
  const StartResponsibleBreakUseCase({required this._repository});

  final ResponsibleRepository _repository;

  Future<ResponsibleState> call({
    required ResponsibleBreakKind kind,
    int? days,
    int? months,
  }) => _repository.startBreak(kind: kind, days: days, months: months);
}
