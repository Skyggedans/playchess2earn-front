enum StompErrorCode {
  gameNotFound('GAME_NOT_FOUND'),
  gameNotStarted('GAME_NOT_STARTED'),
  moveNotValid('MOVE_NOT_VALID'),
  noPieceAtSquare('NO_PIECE_AT_SQUARE'),

  /// The move was sent by the player whose turn it is not.
  notYourTurn('NOT_YOUR_TURN'),

  /// The move names a ply the board is not at: a frame delivered twice, or
  /// replayed from an earlier position. The board resyncs from the frames.
  moveOutOfOrder('MOVE_OUT_OF_ORDER'),

  /// The accept or the decline named an offer that is no longer the one
  /// standing: the opponent took it back and made another before the answer
  /// arrived. Nothing was written; the board shows the offer standing now.
  offerMismatch('OFFER_MISMATCH'),

  /// The command named a round the board has left — a late copy of something
  /// sent before the rematch. Nothing was written; the board resyncs.
  roundMismatch('ROUND_MISMATCH'),
  offerAlreadySent('OFFER_ALREADY_SENT'),
  offerSentToSelf('OFFER_SENT_TO_SELF'),
  userNotInGame('USER_NOT_IN_GAME'),
  unableToCancelGame('UNABLE_TO_CANCEL_GAME'),
  unableToConfirmOffer('UNABLE_TO_CONFIRM_OFFER'),
  unableToRevertMove('UNABLE_TO_REVERT_MOVE'),

  /// Giving time was asked of a board with no running clock to credit.
  unableToAddTime('UNABLE_TO_ADD_TIME'),

  /// The command was computed from a board another write has since replaced
  /// (the game row is optimistically locked on the server). The current frame
  /// is republished alongside, so the board resyncs; the player may resend.
  gameStateStale('GAME_STATE_STALE'),

  /// The player who acted may not stake what a staked rematch asks of them
  /// right now: their balance, a play limit, a lock. Sent to them alone.
  stakeRefused('STAKE_REFUSED'),

  /// The other player may not stake what a staked rematch asks. Sent to the
  /// player who acted, and says only that.
  opponentStakeRefused('OPPONENT_STAKE_REFUSED'),
  chatMessageEmpty('CHAT_MESSAGE_EMPTY'),
  chatMessageTooLong('CHAT_MESSAGE_TOO_LONG'),
  chatRateLimited('CHAT_RATE_LIMITED'),
  chatMuted('CHAT_MUTED'),
  chatDmNotAllowed('CHAT_DM_NOT_ALLOWED'),

  /// The reply quoted a message the Tribunal has hidden. Refused rather than
  /// posted without the quote, and sent to the sender alone.
  chatReplyUnavailable('CHAT_REPLY_UNAVAILABLE'),

  /// A code this build does not know.
  ///
  /// [fromCode] used to throw on one, and it is called from inside a STOMP
  /// frame callback — so a server that learned a new code would make every
  /// older client throw deep in its transport rather than shrug at one message
  /// it cannot name. A deployment must be able to add a code.
  unknown('UNKNOWN');

  final String code;

  const StompErrorCode(this.code);

  factory StompErrorCode.fromCode(String code) => values.firstWhere(
    (element) => element.code == code,
    orElse: () => unknown,
  );
}
