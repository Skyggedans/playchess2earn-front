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
  .IN_GAME => .inGame,
  .PRIVATE => .private,
  .SYSTEM => .system,
};

ChatMessageModelType chatMessageTypeToChatMessageModelType(
  ChatMessageType source,
) => switch (source) {
  .inGame => .IN_GAME,
  .private => .PRIVATE,
  .system => .SYSTEM,
};

GameSideSelection gameModelColorToGameSide(GameModelSide source) =>
    switch (source) {
      .BLACK => .black,
      .WHITE => .white,
      .RANDOM => .random,
    };

GameModelSide gameSideToGameModelColor(GameSideSelection source) =>
    switch (source) {
      .black => .BLACK,
      .white => .WHITE,
      .random => .RANDOM,
    };

GameType gameModelTypeToGameType(GameModelType source) => switch (source) {
  .CHALLENGE => .challenge,
  .PUBLIC => .public,
};

GameModelType gameTypeToGameModelType(GameType source) => switch (source) {
  .challenge => .CHALLENGE,
  .public => .PUBLIC,
};

GameVariant gameModelModeToGameVariant(GameModelVariant source) =>
    switch (source) {
      .ANTICHESS => .antiChess,
      .ATOMIC => .atomic,
      .CLASSIC => .classic,
      .CRAZY_HOUSE => .crazyHouse,
      .CHESS_960 => .chess960,
      .HORDE => .horde,
      .KING_OF_HILL => .kingOfTheHill,
      .RACING_KINGS => .racingKings,
      .THREE_CHECK => .threeCheck,
    };

GameModelVariant gameVariantToGameModelMode(GameVariant source) =>
    switch (source) {
      .antiChess => .ANTICHESS,
      .atomic => .ATOMIC,
      .chess960 => .CHESS_960,
      .classic => .CLASSIC,
      .crazyHouse => .CRAZY_HOUSE,
      .horde => .HORDE,
      .kingOfTheHill => .KING_OF_HILL,
      .racingKings => .RACING_KINGS,
      .threeCheck => .THREE_CHECK,
    };

LobbyStatus gameModelStatusToGameStatus(GameModelStatus source) =>
    switch (source) {
      .WAIT => .waiting,
      .ACCEPTED => .accepted,
      .CANCELED => .canceled,
    };

GameModelStatus gameStatusToGameModelStatus(LobbyStatus source) =>
    switch (source) {
      .waiting => .WAIT,
      .accepted => .ACCEPTED,
      .canceled => .CANCELED,
    };

GameTimeLimit gameModelTimeToGameTimeLimit(GameModelTimeLimit source) =>
    switch (source) {
      .UNLIMITED => .unlimited,
      .LIMITED => .limited,
    };

GameModelTimeLimit gameTimeLimitToGameModelTime(GameTimeLimit source) =>
    switch (source) {
      .unlimited => .UNLIMITED,
      .limited => .LIMITED,
    };

GameSide gameStateModelSideToGameSide(GameStateModelSide source) =>
    switch (source) {
      .BLACK => .black,
      .WHITE => .white,
    };

GameModelRating gameRatingToGameModelRating(GameRating source) =>
    switch (source) {
      .casual => .CASUAL,
      .rated => .RATED,
    };

GameRating gameModelRatingToGameRating(GameModelRating source) =>
    switch (source) {
      .CASUAL => .casual,
      .RATED => .rated,
    };

GameStateModelSide gameSideToGameStateModelSide(GameSide source) =>
    switch (source) {
      .black => .BLACK,
      .white => .WHITE,
    };

GameStatus gameStateModelStatusToGameStatus(GameStateModelStatus source) =>
    switch (source) {
      .CANCEL => .aborted,
      .DRAW => .drawn,
      .FINISH => .finished,
      .GIVE_UP => .givenUp,
      .OFFER_DRAW => .drawOffered,
      .OFFER_REVERT_MOVE => .revertMoveOffered,
      .PROGRESS => .inProgress,
      .RESIGN => .resigned,
      .REVERT_MOVE => .moveReverted,
      .START => .started,
      .TIMEOUT => .timedOut,
      .WAITING_FOR_OPPONENT => .waitingForOpponent,
    };

GameStateModelStatus gameStatusToGameStateModelStatus(GameStatus source) =>
    switch (source) {
      .aborted => .CANCEL,
      .drawn => .DRAW,
      .drawOffered => .OFFER_DRAW,
      .finished => .FINISH,
      .givenUp => .GIVE_UP,
      .inProgress => .PROGRESS,
      .resigned => .RESIGN,
      .moveReverted => .REVERT_MOVE,
      .revertMoveOffered => .OFFER_REVERT_MOVE,
      .started => .START,
      .timedOut => .TIMEOUT,
      .waitingForOpponent => .WAITING_FOR_OPPONENT,
    };

NotificationModelType notificationTypeToNotificationModelType(
  NotificationType source,
) => switch (source) {
  .inviteToGame => .INVITE_TO_GAME,
  .gameAccepted => .GAME_ACCEPTED,
};

NotificationType notificationModelTypeToNotificationType(
  NotificationModelType source,
) => switch (source) {
  .INVITE_TO_GAME => .inviteToGame,
  .GAME_ACCEPTED => .gameAccepted,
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
