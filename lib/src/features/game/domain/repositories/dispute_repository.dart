import 'package:playchess2earn/src/features/game/domain/entities/dispute.dart';

abstract interface class DisputeRepository {
  /// Files [dispute] for review. Succeeds silently — the server records the
  /// claim and answers nothing a player can act on yet.
  Future<void> file(Dispute dispute);
}
