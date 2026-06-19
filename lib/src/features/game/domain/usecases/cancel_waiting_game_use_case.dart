/// Cancels a table that is still waiting for an opponent. A waiting game lives
/// in the lobby's waiting list — no game session has started yet — so the
/// cancellation is a lobby operation, injected here as a port. The lobby
/// provides the implementation.
class CancelWaitingGameUseCase {
  const CancelWaitingGameUseCase({required this._cancelGame});

  final Future<void> Function(String) _cancelGame;

  Future<void> call(String gameId) => _cancelGame(gameId);
}
