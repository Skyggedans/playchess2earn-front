enum StompErrorCode {
  gameNotFound('GAME_NOT_FOUND'),
  gameNotStarted('GAME_NOT_STARTED'),
  moveNotValid('MOVE_NOT_VALID'),
  noPieceAtSquare('NO_PIECE_AT_SQUARE'),
  offerAlreadySent('OFFER_ALREADY_SENT'),
  offerSentToSelf('OFFER_SENT_TO_SELF'),
  userNotInGame('USER_NOT_IN_GAME'),
  unableToCancelGame('UNABLE_TO_CANCEL_GAME'),
  unableToConfirmOffer('UNABLE_TO_CONFIRM_OFFER'),
  unableToRevertMove('UNABLE_TO_REVERT_MOVE');

  final String code;

  const StompErrorCode(this.code);

  factory StompErrorCode.fromCode(String code) =>
      values.firstWhere((element) => element.code == code,
          orElse: () => throw ArgumentError('Wrong error code $code'));
}
