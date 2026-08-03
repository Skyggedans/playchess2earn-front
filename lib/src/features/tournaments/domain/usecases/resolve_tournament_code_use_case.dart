import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournaments_repository.dart';

/// Turns a `/t/{slug}` invite link into the tournament id behind it.
class ResolveTournamentCodeUseCase {
  const ResolveTournamentCodeUseCase({required this._repository});

  final TournamentsRepository _repository;

  Future<String> call(String slug) => _repository.resolveCode(slug);
}
