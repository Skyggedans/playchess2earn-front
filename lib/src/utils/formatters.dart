import 'package:money2/money2.dart';

String formatDurationInHhMm(Duration value) {
  final hh = (value.inHours).toString().padLeft(2, '0');
  final mm = (value.inMinutes % 60).toString().padLeft(2, '0');

  return '$hh:$mm';
}

String formatDurationInHhMmSs(Duration value) {
  final hh = (value.inHours).toString().padLeft(2, '0');
  final mm = (value.inMinutes % 60).toString().padLeft(2, '0');
  final ss = (value.inSeconds % 60).toString().padLeft(2, '0');

  return '$hh:$mm:$ss';
}

String formatDurationInFractionalMins(Duration value) => switch (value) {
      Duration(inMinutes: 0, inSeconds: 15) => '¼',
      Duration(inMinutes: 0, inSeconds: 30) => '½',
      Duration(inMinutes: 0, inSeconds: 45) => '¾',
      Duration(inMinutes: 1, inSeconds: 30) => '1.5',
      _ => value.inMinutes.toString(),
    };

String formatMoneyNoTrailingZeroes(Money value) =>
    value.format(value.decimalPart == BigInt.zero ? '0' : '0.00');
