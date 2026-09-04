import 'package:playchess2earn/src/core/utils/formatters.dart';

// Formatters for the profile header stat strip.

/// Formats an engaged-play-time total (milliseconds) as a compact
/// "17 d 13 h" / "13 h 20 m" / "20 m" string.
String formatPlayedTime(int ms) {
  final totalMinutes = ms ~/ 60000;
  final days = totalMinutes ~/ (24 * 60);
  final hours = (totalMinutes ~/ 60) % 24;
  final minutes = totalMinutes % 60;

  if (days > 0) {
    return '$days d $hours h';
  }

  if (hours > 0) {
    return '$hours h $minutes m';
  }

  return '$minutes m';
}

/// Formats the share of ended games that reached a real conclusion as a whole
/// percentage (e.g. "96%"), or [unknownStat] when the user has no ended games
/// yet.
String completedPct(int? completed, int? started) {
  if (started == null || started == 0) {
    return unknownStat;
  }

  final pct = ((completed ?? 0) / started * 100).round();

  return '$pct%';
}
