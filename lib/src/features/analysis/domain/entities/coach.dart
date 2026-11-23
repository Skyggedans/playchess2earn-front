import 'package:flutter/foundation.dart';

/// Who said a line of the conversation with the coach.
enum CoachRole { user, assistant }

/// One line of the conversation with the coach. The server keeps none of it,
/// so the whole of it goes back with every question (EG-795).
@immutable
class CoachTurn {
  const CoachTurn({required this.role, required this.text});

  final CoachRole role;
  final String text;

  @override
  bool operator ==(Object other) =>
      other is CoachTurn && other.role == role && other.text == text;

  @override
  int get hashCode => Object.hash(role, text);

  @override
  String toString() => 'CoachTurn(${role.name}: $text)';
}

/// A question to the coach about one round of a finished game.
@immutable
class CoachQuestion {
  const CoachQuestion({
    required this.gameId,
    required this.question,
    this.round,
    this.ply,
    this.lang,
    this.history = const [],
  });

  final String gameId;
  final int? round;

  /// The move asked about, 1-based over the round's plies — null for a
  /// question about the whole game (EG-806).
  final int? ply;

  /// The language tag the answer should be written in.
  final String? lang;
  final String question;

  /// What was said before, oldest first.
  final List<CoachTurn> history;
}

/// One step of a streamed answer.
sealed class CoachEvent {
  const CoachEvent();
}

/// More of the answer — appended to what has arrived so far.
final class CoachDelta extends CoachEvent {
  const CoachDelta({required this.text});

  final String text;

  @override
  bool operator ==(Object other) => other is CoachDelta && other.text == text;

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() => 'CoachDelta($text)';
}

/// The answer is complete.
final class CoachDone extends CoachEvent {
  const CoachDone({this.remainingFreeQuestions});

  final int? remainingFreeQuestions;

  @override
  bool operator ==(Object other) =>
      other is CoachDone &&
      other.remainingFreeQuestions == remainingFreeQuestions;

  @override
  int get hashCode => remainingFreeQuestions.hashCode;

  @override
  String toString() => 'CoachDone($remainingFreeQuestions)';
}

/// Why an answer that had started was abandoned.
enum CoachAnswerFailure { refused, failed }

/// The answer was abandoned part-way: whatever of it arrived is to be thrown
/// away, and the question was not counted.
final class CoachAnswerFailed extends CoachEvent {
  const CoachAnswerFailed({
    required this.failure,
    this.message,
    this.remainingFreeQuestions,
  });

  final CoachAnswerFailure failure;
  final String? message;
  final int? remainingFreeQuestions;

  @override
  bool operator ==(Object other) =>
      other is CoachAnswerFailed &&
      other.failure == failure &&
      other.message == message &&
      other.remainingFreeQuestions == remainingFreeQuestions;

  @override
  int get hashCode => Object.hash(failure, message, remainingFreeQuestions);

  @override
  String toString() =>
      'CoachAnswerFailed(${failure.name}, $message, $remainingFreeQuestions)';
}

/// Why the server would not start an answer at all. None of these counts a
/// question.
enum CoachRejectionReason {
  invalid,
  signedOut,
  notFound,
  gameNotFinished,
  analysisNotReady,
  unavailable,

  /// The round's AI analysis is not unlocked (EG-807).
  locked,

  /// The round's questions are all used (EG-807).
  questionsExhausted,
  unknown,
}

/// The server turned the question down before answering it — or it never got
/// there, which is [CoachRejectionReason.unknown].
class CoachRejected implements Exception {
  const CoachRejected(this.reason, {this.message});

  final CoachRejectionReason reason;
  final String? message;

  @override
  String toString() => 'CoachRejected(${reason.name}: $message)';
}
