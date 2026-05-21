import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';

class StompException extends Error {
  StompException(this.code, this.message);

  final StompErrorCode code;
  final String? message;
}
