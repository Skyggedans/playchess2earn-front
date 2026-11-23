import 'package:playchess2earn/src/features/analysis/domain/entities/coach.dart';

abstract interface class CoachRepository {
  /// Streams the coach's answer to [question]. A refusal before the answer
  /// starts arrives as a [CoachRejected] error on the stream.
  Stream<CoachEvent> ask(CoachQuestion question);
}
