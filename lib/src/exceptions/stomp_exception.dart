import 'package:playchess2earn/src/enums/enums.dart';

class StompException extends Error {
  StompException(this.code, this.message);

  final StompErrorCode code;
  final String? message;
}
