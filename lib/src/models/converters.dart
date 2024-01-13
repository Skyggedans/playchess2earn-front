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
  TypeConverter<Duration, int>(durationToInt),
  TypeConverter<double, Money>(doubleToMoney),
  TypeConverter<Money, double>(moneyToDouble),
  TypeConverter<User, UserModel>(userToUserModel),
  TypeConverter<LobbyColor, GameSide>(lobbyColorToGameSide),
  TypeConverter<GameSide, LobbyColor>(gameSideToLobbyColor),
  TypeConverter<LobbyType, GameKind>(lobbyTypeToGameKind),
  TypeConverter<GameKind, LobbyType>(gameKindToLobbyType),
  TypeConverter<LobbyGameMode, GameType>(lobbyGameModeToGameType),
  TypeConverter<GameType, LobbyGameMode>(gameTypeToLobbyGameMode),
  TypeConverter<LobbyStatus, GameStatus>(lobbyStatusToGameStatus),
  TypeConverter<GameStatus, LobbyStatus>(gameStatusToLobbyStatus),
  TypeConverter<LobbyStatus, GameStatus>(lobbyStatusToGameStatus),
  TypeConverter<LobbyGameTime, GameTimeLimit>(lobbyGameTimeToGameTimeLimit),
  TypeConverter<GameTimeLimit, LobbyGameTime>(gameTimeLimitToLobbyGameTime),
  TypeConverter<UserModel, User>(userModelToUser),
];

int doubleToInt(double source) => source.truncate();

double intToDouble(int source) => source.toDouble();

int? doubleToIntNullable(double? source) => source?.truncate();

double? intToDoubleNullable(int? source) => source?.toDouble();

DateTime stringToDateTime(String source) => DateTime.parse(source);

String dateTimeToString(DateTime source) => source.toIso8601String();

Duration intToDuration(int source) => Duration(seconds: source);

int durationToInt(Duration source) => source.inSeconds;

Money doubleToMoney(double source) =>
    Money.parse(source.toString(), code: 'USDT');

double moneyToDouble(Money source) => source.amount.toDecimal().toDouble();

GameSide lobbyColorToGameSide(LobbyColor source) => switch (source) {
      LobbyColor.BLACK => GameSide.black,
      LobbyColor.WHITE => GameSide.white,
      LobbyColor.RANDOM => GameSide.random,
    };

LobbyColor gameSideToLobbyColor(GameSide source) => switch (source) {
      GameSide.black => LobbyColor.BLACK,
      GameSide.white => LobbyColor.WHITE,
      GameSide.random => LobbyColor.RANDOM,
    };

GameKind lobbyTypeToGameKind(LobbyType source) => switch (source) {
      LobbyType.CHALLENGE => GameKind.challenge,
      LobbyType.PUBLIC => GameKind.public,
    };

LobbyType gameKindToLobbyType(GameKind source) => switch (source) {
      GameKind.challenge => LobbyType.CHALLENGE,
      GameKind.public => LobbyType.PUBLIC,
    };

GameType lobbyGameModeToGameType(LobbyGameMode source) => switch (source) {
      LobbyGameMode.CLASSIC => GameType.classic,
    };

LobbyGameMode gameTypeToLobbyGameMode(GameType source) => switch (source) {
      GameType.classic => LobbyGameMode.CLASSIC,
      GameType.crazyHouse => LobbyGameMode.CLASSIC,
      GameType.chess360 => LobbyGameMode.CLASSIC,
      GameType.kingOfTheHill => LobbyGameMode.CLASSIC,
      GameType.threeCheck => LobbyGameMode.CLASSIC,
      GameType.antiChess => LobbyGameMode.CLASSIC,
      GameType.atomic => LobbyGameMode.CLASSIC,
      GameType.horde => LobbyGameMode.CLASSIC,
      _ => LobbyGameMode.CLASSIC,
    };

GameStatus lobbyStatusToGameStatus(LobbyStatus source) => switch (source) {
      LobbyStatus.WAIT => GameStatus.waiting,
      LobbyStatus.ACCEPTED => GameStatus.accepted,
      LobbyStatus.CANCELED => GameStatus.canceled,
    };

LobbyStatus gameStatusToLobbyStatus(GameStatus source) => switch (source) {
      GameStatus.waiting => LobbyStatus.WAIT,
      GameStatus.accepted => LobbyStatus.ACCEPTED,
      GameStatus.canceled => LobbyStatus.CANCELED,
    };

GameTimeLimit lobbyGameTimeToGameTimeLimit(LobbyGameTime source) =>
    switch (source) {
      LobbyGameTime.UNLIMITED => GameTimeLimit.unlimited,
      LobbyGameTime.LIMITED => GameTimeLimit.limited,
    };

LobbyGameTime gameTimeLimitToLobbyGameTime(GameTimeLimit source) =>
    switch (source) {
      GameTimeLimit.unlimited => LobbyGameTime.UNLIMITED,
      GameTimeLimit.limited => LobbyGameTime.LIMITED,
    };

UserModel userToUserModel(User source) => UserModel.fromEntity(source);

User userModelToUser(UserModel source) => source.toEntity();
