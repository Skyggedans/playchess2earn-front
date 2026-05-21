import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/core/network/pagination/page.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/chat/domain/enums/chat_message_type.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_rating.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side_selection.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_time_limit.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_type.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/notifications/domain/enums/notification_type.dart';
import 'package:playchess2earn/src/core/network/pagination/pagination.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:playchess2earn/src/features/game/data/models/game.dart';
import 'package:playchess2earn/src/features/lobby/data/models/lobby.dart';
import 'package:playchess2earn/src/features/notifications/data/models/notification.dart';
import 'package:playchess2earn/src/features/user/data/models/user.dart';

const converters = [
  TypeConverter<int, double>(intToDouble),
  TypeConverter<double, int>(doubleToInt),
  TypeConverter<String, DateTime>(stringToDateTime),
  TypeConverter<DateTime, String>(dateTimeToString),
  TypeConverter<int, Duration>(intToDuration),
  TypeConverter<int?, Duration>(intNullToDuration),
  TypeConverter<Duration, int>(durationToInt),
  TypeConverter<Duration, int?>(durationToIntNull),
  TypeConverter<double, Money>(doubleToMoney),
  TypeConverter<Money, double>(moneyToDouble),
  TypeConverter<User, UserModel>(userToUserModel),
  TypeConverter<ChatMessageModelType, ChatMessageType>(
    chatMessageModelTypeToChatMessageType,
  ),
  TypeConverter<ChatMessageType, ChatMessageModelType>(
    chatMessageTypeToChatMessageModelType,
  ),
  TypeConverter<GameModelSide, GameSideSelection>(gameModelColorToGameSide),
  TypeConverter<GameSideSelection, GameModelSide>(gameSideToGameModelColor),
  TypeConverter<GameModelType, GameType>(gameModelTypeToGameType),
  TypeConverter<GameType, GameModelType>(gameTypeToGameModelType),
  TypeConverter<GameModelVariant, GameVariant>(gameModelModeToGameVariant),
  TypeConverter<GameVariant, GameModelVariant>(gameVariantToGameModelMode),
  TypeConverter<GameModelStatus, LobbyStatus>(gameModelStatusToGameStatus),
  TypeConverter<LobbyStatus, GameModelStatus>(gameStatusToGameModelStatus),
  TypeConverter<GameModelTimeLimit, GameTimeLimit>(
    gameModelTimeToGameTimeLimit,
  ),
  TypeConverter<GameTimeLimit, GameModelTimeLimit>(
    gameTimeLimitToGameModelTime,
  ),
  TypeConverter<GameModelRating, GameRating>(gameModelRatingToGameRating),
  TypeConverter<GameRating, GameModelRating>(gameRatingToGameModelRating),
  TypeConverter<GameStateModelSide, GameSide>(gameStateModelSideToGameSide),
  TypeConverter<GameSide, GameStateModelSide>(gameSideToGameStateModelSide),
  TypeConverter<GameStateModelStatus, GameStatus>(
    gameStateModelStatusToGameStatus,
  ),
  TypeConverter<GameStatus, GameStateModelStatus>(
    gameStatusToGameStateModelStatus,
  ),
  TypeConverter<NotificationType, NotificationModelType>(
    notificationTypeToNotificationModelType,
  ),
  TypeConverter<NotificationModelType, NotificationType>(
    notificationModelTypeToNotificationType,
  ),
  TypeConverter<User, UserModel>(userToUserModel),
  TypeConverter<UserModel, User>(userModelToUser),
  TypeConverter<StompUserModel, User>(stompUserModelToUser),
  TypeConverter<Game, GameModel>(gameToGameModel),
  TypeConverter<PageModel<GameModel>, Page<Game, LobbySorting>>(
    pageModelWithGameModelToPageWithGameAndLobbySorting,
  ),
  TypeConverter<GameModel, Game>(gameModelToGame),
  TypeConverter<StompGameModel, Game>(stompGameModelToGame),
  TypeConverter<StompGameStateModel, GameState>(gameStateModelToGameState),
];

int doubleToInt(double source) => source.truncate();

double intToDouble(int source) => source.toDouble();

int? doubleToIntNullable(double? source) => source?.truncate();

double? intToDoubleNullable(int? source) => source?.toDouble();

DateTime stringToDateTime(String source) => DateTime.parse(source);

String dateTimeToString(DateTime source) => source.toIso8601String();

Duration intToDuration(int source) => Duration(milliseconds: source);

Duration intNullToDuration(int? source) =>
    source != null ? Duration(milliseconds: source) : Duration.zero;

int durationToInt(Duration source) => source.inMilliseconds;

int? durationToIntNull(Duration source) => source.inMilliseconds;

Money doubleToMoney(double source) =>
    Money.parse(source.toString(), isoCode: 'USDT');

double moneyToDouble(Money source) => source.amount.toDecimal().toDouble();

ChatMessageType chatMessageModelTypeToChatMessageType(
  ChatMessageModelType source,
) => switch (source) {
  ChatMessageModelType.IN_GAME => ChatMessageType.inGame,
  ChatMessageModelType.PRIVATE => ChatMessageType.private,
  ChatMessageModelType.SYSTEM => ChatMessageType.system,
};

ChatMessageModelType chatMessageTypeToChatMessageModelType(
  ChatMessageType source,
) => switch (source) {
  ChatMessageType.inGame => ChatMessageModelType.IN_GAME,
  ChatMessageType.private => ChatMessageModelType.PRIVATE,
  ChatMessageType.system => ChatMessageModelType.SYSTEM,
};

GameSideSelection gameModelColorToGameSide(GameModelSide source) =>
    switch (source) {
      GameModelSide.BLACK => GameSideSelection.black,
      GameModelSide.WHITE => GameSideSelection.white,
      GameModelSide.RANDOM => GameSideSelection.random,
    };

GameModelSide gameSideToGameModelColor(GameSideSelection source) =>
    switch (source) {
      GameSideSelection.black => GameModelSide.BLACK,
      GameSideSelection.white => GameModelSide.WHITE,
      GameSideSelection.random => GameModelSide.RANDOM,
    };

GameType gameModelTypeToGameType(GameModelType source) => switch (source) {
  GameModelType.CHALLENGE => GameType.challenge,
  GameModelType.PUBLIC => GameType.public,
};

GameModelType gameTypeToGameModelType(GameType source) => switch (source) {
  GameType.challenge => GameModelType.CHALLENGE,
  GameType.public => GameModelType.PUBLIC,
};

GameVariant gameModelModeToGameVariant(GameModelVariant source) =>
    switch (source) {
      GameModelVariant.ANTICHESS => GameVariant.antiChess,
      GameModelVariant.ATOMIC => GameVariant.atomic,
      GameModelVariant.CLASSIC => GameVariant.classic,
      GameModelVariant.CRAZY_HOUSE => GameVariant.crazyHouse,
      GameModelVariant.CHESS_960 => GameVariant.chess960,
      GameModelVariant.HORDE => GameVariant.horde,
      GameModelVariant.KING_OF_HILL => GameVariant.kingOfTheHill,
      GameModelVariant.RACING_KINGS => GameVariant.racingKings,
      GameModelVariant.THREE_CHECK => GameVariant.threeCheck,
    };

GameModelVariant gameVariantToGameModelMode(GameVariant source) =>
    switch (source) {
      GameVariant.antiChess => GameModelVariant.ANTICHESS,
      GameVariant.atomic => GameModelVariant.ATOMIC,
      GameVariant.chess960 => GameModelVariant.CHESS_960,
      GameVariant.classic => GameModelVariant.CLASSIC,
      GameVariant.crazyHouse => GameModelVariant.CRAZY_HOUSE,
      GameVariant.horde => GameModelVariant.HORDE,
      GameVariant.kingOfTheHill => GameModelVariant.KING_OF_HILL,
      GameVariant.racingKings => GameModelVariant.RACING_KINGS,
      GameVariant.threeCheck => GameModelVariant.THREE_CHECK,
    };

LobbyStatus gameModelStatusToGameStatus(GameModelStatus source) =>
    switch (source) {
      GameModelStatus.WAIT => LobbyStatus.waiting,
      GameModelStatus.ACCEPTED => LobbyStatus.accepted,
      GameModelStatus.CANCELED => LobbyStatus.canceled,
    };

GameModelStatus gameStatusToGameModelStatus(LobbyStatus source) =>
    switch (source) {
      LobbyStatus.waiting => GameModelStatus.WAIT,
      LobbyStatus.accepted => GameModelStatus.ACCEPTED,
      LobbyStatus.canceled => GameModelStatus.CANCELED,
    };

GameTimeLimit gameModelTimeToGameTimeLimit(GameModelTimeLimit source) =>
    switch (source) {
      GameModelTimeLimit.UNLIMITED => GameTimeLimit.unlimited,
      GameModelTimeLimit.LIMITED => GameTimeLimit.limited,
    };

GameModelTimeLimit gameTimeLimitToGameModelTime(GameTimeLimit source) =>
    switch (source) {
      GameTimeLimit.unlimited => GameModelTimeLimit.UNLIMITED,
      GameTimeLimit.limited => GameModelTimeLimit.LIMITED,
    };

GameSide gameStateModelSideToGameSide(GameStateModelSide source) =>
    switch (source) {
      GameStateModelSide.BLACK => GameSide.black,
      GameStateModelSide.WHITE => GameSide.white,
    };

GameModelRating gameRatingToGameModelRating(GameRating source) =>
    switch (source) {
      GameRating.casual => GameModelRating.CASUAL,
      GameRating.rated => GameModelRating.RATED,
    };

GameRating gameModelRatingToGameRating(GameModelRating source) =>
    switch (source) {
      GameModelRating.CASUAL => GameRating.casual,
      GameModelRating.RATED => GameRating.rated,
    };

GameStateModelSide gameSideToGameStateModelSide(GameSide source) =>
    switch (source) {
      GameSide.black => GameStateModelSide.BLACK,
      GameSide.white => GameStateModelSide.WHITE,
    };

GameStatus gameStateModelStatusToGameStatus(GameStateModelStatus source) =>
    switch (source) {
      GameStateModelStatus.CANCEL => GameStatus.aborted,
      GameStateModelStatus.DRAW => GameStatus.drawn,
      GameStateModelStatus.FINISH => GameStatus.finished,
      GameStateModelStatus.GIVE_UP => GameStatus.givenUp,
      GameStateModelStatus.OFFER_DRAW => GameStatus.drawOffered,
      GameStateModelStatus.OFFER_REVERT_MOVE => GameStatus.revertMoveOffered,
      GameStateModelStatus.PROGRESS => GameStatus.inProgress,
      GameStateModelStatus.RESIGN => GameStatus.resigned,
      GameStateModelStatus.REVERT_MOVE => GameStatus.moveReverted,
      GameStateModelStatus.START => GameStatus.started,
      GameStateModelStatus.TIMEOUT => GameStatus.timedOut,
      GameStateModelStatus.WAITING_FOR_OPPONENT =>
        GameStatus.waitingForOpponent,
    };

GameStateModelStatus gameStatusToGameStateModelStatus(GameStatus source) =>
    switch (source) {
      GameStatus.aborted => GameStateModelStatus.CANCEL,
      GameStatus.drawn => GameStateModelStatus.DRAW,
      GameStatus.drawOffered => GameStateModelStatus.OFFER_DRAW,
      GameStatus.finished => GameStateModelStatus.FINISH,
      GameStatus.givenUp => GameStateModelStatus.GIVE_UP,
      GameStatus.inProgress => GameStateModelStatus.PROGRESS,
      GameStatus.resigned => GameStateModelStatus.RESIGN,
      GameStatus.moveReverted => GameStateModelStatus.REVERT_MOVE,
      GameStatus.revertMoveOffered => GameStateModelStatus.OFFER_REVERT_MOVE,
      GameStatus.started => GameStateModelStatus.START,
      GameStatus.timedOut => GameStateModelStatus.TIMEOUT,
      GameStatus.waitingForOpponent =>
        GameStateModelStatus.WAITING_FOR_OPPONENT,
    };

NotificationModelType notificationTypeToNotificationModelType(
  NotificationType source,
) => switch (source) {
  NotificationType.inviteToGame => NotificationModelType.INVITE_TO_GAME,
  NotificationType.gameAccepted => NotificationModelType.GAME_ACCEPTED,
};

NotificationType notificationModelTypeToNotificationType(
  NotificationModelType source,
) => switch (source) {
  NotificationModelType.INVITE_TO_GAME => NotificationType.inviteToGame,
  NotificationModelType.GAME_ACCEPTED => NotificationType.gameAccepted,
};

User userModelToUser(UserModel source) => source.toEntity();

User stompUserModelToUser(StompUserModel source) => source.toEntity();

UserModel userToUserModel(User source) => UserModel.fromEntity(source);

Game gameModelToGame(GameModel source) => source.toEntity();

Game stompGameModelToGame(StompGameModel source) => source.toEntity();

GameModel gameToGameModel(Game source) => GameModel.fromEntity(source);

ChatMessageModel chatMessageToChatMessageModel(ChatMessage source) =>
    ChatMessageModel.fromEntity(source);

Page<Game, LobbySorting> pageModelWithGameModelToPageWithGameAndLobbySorting(
  PageModel<GameModel> source,
) => _pageModelToPage(source);

GameState gameStateModelToGameState(StompGameStateModel source) =>
    source.toEntity();

Page<E, S> _pageModelToPage<T, E, S>(PageModel<T> source) =>
    source.toEntity<E, S>();
