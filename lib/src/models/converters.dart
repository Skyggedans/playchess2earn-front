import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/models/models.dart';

const converters = [
  TypeConverter<int, double>(intToDouble),
  TypeConverter<double, int>(doubleToInt),
  TypeConverter<String, DateTime>(stringToDateTime),
  TypeConverter<DateTime, String>(dateTimeToString),
  TypeConverter<int, Duration>(intToDuration),
  TypeConverter<int?, Duration>(intNullToDuration),
  TypeConverter<Duration, int>(durationToInt),
  TypeConverter<double, Money>(doubleToMoney),
  TypeConverter<Money, double>(moneyToDouble),
  TypeConverter<User, UserModel>(userToUserModel),
  TypeConverter<GameModelColor, GameSideSelection>(gameModelColorToGameSide),
  TypeConverter<GameSideSelection, GameModelColor>(gameSideToGameModelColor),
  TypeConverter<GameModelType, GameType>(gameModelTypeToGameType),
  TypeConverter<GameType, GameModelType>(gameTypeToGameModelType),
  TypeConverter<GameModelMode, GameVariant>(gameModelModeToGameVariant),
  TypeConverter<GameVariant, GameModelMode>(gameVariantToGameModelMode),
  TypeConverter<GameModelStatus, LobbyStatus>(gameModelStatusToGameStatus),
  TypeConverter<LobbyStatus, GameModelStatus>(gameStatusToGameModelStatus),
  TypeConverter<GameModelTime, GameTimeLimit>(gameModelTimeToGameTimeLimit),
  TypeConverter<GameTimeLimit, GameModelTime>(gameTimeLimitToGameModelTime),
  TypeConverter<GameModelRating, GameRating>(gameModelRatingToGameRating),
  TypeConverter<GameRating, GameModelRating>(gameRatingToGameModelRating),
  TypeConverter<GameStateModelSide, GameSide>(gameStateModelSideToGameSide),
  TypeConverter<GameSide, GameStateModelSide>(gameSideToGameStateModelSide),
  TypeConverter<GameStateModelStatus, GameStatus>(
      gameStateModelStatusToGameStatus),
  TypeConverter<GameStatus, GameStateModelStatus>(
      gameStatusToGameStateModelStatus),
  TypeConverter<User, UserModel>(userToUserModel),
  TypeConverter<UserModel, User>(userModelToUser),
  TypeConverter<Game, GameModel>(gameToGameModel),
  TypeConverter<PageModel<GameModel>, Page<Game, LobbySorting>>(
      pageModelWithGameModelToPageWithGameAndLobbySorting),
  TypeConverter<GameModel, Game>(gameModelToGame),
  TypeConverter<GameStateModel, GameState>(gameStateModelToGameState),
];

int doubleToInt(double source) => source.truncate();

double intToDouble(int source) => source.toDouble();

int? doubleToIntNullable(double? source) => source?.truncate();

double? intToDoubleNullable(int? source) => source?.toDouble();

DateTime stringToDateTime(String source) => DateTime.parse(source);

String dateTimeToString(DateTime source) => source.toIso8601String();

Duration intToDuration(int source) => Duration(seconds: source);

Duration intNullToDuration(int? source) =>
    source != null ? Duration(seconds: source) : Duration.zero;

int durationToInt(Duration source) => source.inSeconds;

Money doubleToMoney(double source) =>
    Money.parse(source.toString(), code: 'USDT');

double moneyToDouble(Money source) => source.amount.toDecimal().toDouble();

GameSideSelection gameModelColorToGameSide(GameModelColor source) =>
    switch (source) {
      GameModelColor.BLACK => GameSideSelection.black,
      GameModelColor.WHITE => GameSideSelection.white,
      GameModelColor.RANDOM => GameSideSelection.random,
    };

GameModelColor gameSideToGameModelColor(GameSideSelection source) =>
    switch (source) {
      GameSideSelection.black => GameModelColor.BLACK,
      GameSideSelection.white => GameModelColor.WHITE,
      GameSideSelection.random => GameModelColor.RANDOM,
    };

GameType gameModelTypeToGameType(GameModelType source) => switch (source) {
      GameModelType.CHALLENGE => GameType.challenge,
      GameModelType.PUBLIC => GameType.public,
    };

GameModelType gameTypeToGameModelType(GameType source) => switch (source) {
      GameType.challenge => GameModelType.CHALLENGE,
      GameType.public => GameModelType.PUBLIC,
    };

GameVariant gameModelModeToGameVariant(GameModelMode source) =>
    switch (source) {
      GameModelMode.CLASSIC => GameVariant.classic,
    };

GameModelMode gameVariantToGameModelMode(GameVariant source) =>
    switch (source) {
      GameVariant.classic => GameModelMode.CLASSIC,
      GameVariant.crazyHouse => GameModelMode.CLASSIC,
      GameVariant.chess360 => GameModelMode.CLASSIC,
      GameVariant.kingOfTheHill => GameModelMode.CLASSIC,
      GameVariant.threeCheck => GameModelMode.CLASSIC,
      GameVariant.antiChess => GameModelMode.CLASSIC,
      GameVariant.atomic => GameModelMode.CLASSIC,
      GameVariant.horde => GameModelMode.CLASSIC,
      _ => GameModelMode.CLASSIC,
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

GameTimeLimit gameModelTimeToGameTimeLimit(GameModelTime source) =>
    switch (source) {
      GameModelTime.UNLIMITED => GameTimeLimit.unlimited,
      GameModelTime.LIMITED => GameTimeLimit.limited,
    };

GameModelTime gameTimeLimitToGameModelTime(GameTimeLimit source) =>
    switch (source) {
      GameTimeLimit.unlimited => GameModelTime.UNLIMITED,
      GameTimeLimit.limited => GameModelTime.LIMITED,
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
    };

User userModelToUser(UserModel source) => source.toEntity();

UserModel userToUserModel(User source) => UserModel.fromEntity(source);

Game gameModelToGame(GameModel source) => source.toEntity();

GameModel gameToGameModel(Game source) => GameModel.fromEntity(source);

Page<Game, LobbySorting> pageModelWithGameModelToPageWithGameAndLobbySorting(
        PageModel<GameModel> source) =>
    _pageModelToPage(source);

GameState gameStateModelToGameState(GameStateModel source) => source.toEntity();

Page<E, S> _pageModelToPage<T, E, S>(PageModel<T> source) =>
    source.toEntity<E, S>();
