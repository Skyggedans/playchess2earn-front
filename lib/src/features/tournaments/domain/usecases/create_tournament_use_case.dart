import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Creates a tournament from the wizard's draft.
class CreateTournamentUseCase {
  const CreateTournamentUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<Tournament> call(TournamentDraft draft) => _repository.create(draft);
}
