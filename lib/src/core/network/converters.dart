import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:money2/money2.dart';

const coreConverters = [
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
