import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/core/diagnostics/expected_errors.dart';
import 'package:playchess2earn/src/core/diagnostics/fingerprint.dart';
import 'package:playchess2earn/src/core/diagnostics/redact.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';

part 'client_error_report.freezed.dart';

/// Where a report came from — the hook that caught it, not the type thrown.
///
/// The server stores it verbatim (upper-cased) and the dashboard groups by it,
/// so a value is a promise about which code path noticed.
enum ClientErrorKind {
  /// An error nobody caught: the zone guard around `main()`, or
  /// `PlatformDispatcher.onError` on a native build.
  uncaught,

  /// `FlutterError.onError` — build, layout, paint and gesture failures.
  flutter,

  /// A provider or notifier ended in an error state.
  provider,

  /// A request got a 5xx or no answer at all. Never a 4xx.
  network,

  /// A STOMP or LiveKit connection went away when nobody asked it to.
  realtime,

  /// A `package:logging` warning that carried an error — the failures the
  /// app already catches and swallows.
  log,
}

/// One thing that went wrong on the client, as the server will see it.
///
/// Built once at the hook and never mutated except for [route], which the
/// reporter adds when it accepts the report. Everything in here is safe to
/// store for a month: [source] paths are redacted, [route] is a matched
/// pattern, and no field ever holds a header, a body or a query.
@freezed
abstract class ClientErrorReport with _$ClientErrorReport {
  const factory ClientErrorReport({
    required ClientErrorKind kind,

    /// What went wrong, first line first. At most [maxMessageLength] chars.
    required String message,

    /// A readable type name for the types the app knows; `runtimeType`
    /// otherwise, which a release build minifies.
    String? errorType,

    /// The first [maxStackTraceLines] lines, at most [maxStackTraceLength]
    /// chars — enough to symbolicate the frames that matter.
    String? stackTrace,

    /// Where it happened: a provider name, a logger name, `stomp`,
    /// `livekit:room`, or `GET /user/{id}/ratings` for a request.
    String? source,
    String? httpMethod,
    int? httpStatus,

    /// The matched router pattern (`/game/:id`), never the concrete URL.
    String? route,
    required DateTime occurredAt,

    /// Groups occurrences of one defect; see `clientErrorFingerprint`.
    required String fingerprint,
  }) = _ClientErrorReport;

  /// Describes [error], caught by the hook [kind] names.
  ///
  /// Riverpod hands a dependent provider its root cause wrapped in a
  /// `ProviderException`, possibly several deep; the report is always about
  /// the root cause, with the root cause's own stack. [message], when given,
  /// is a caller headline the error text follows — a log record's words.
  /// [source] defaults to the request for a transport failure.
  factory ClientErrorReport.fromError(
    ClientErrorKind kind,
    Object error,
    StackTrace? stack, {
    String? source,
    String? message,
  }) {
    final cause = unwrapProviderException(error);
    final rootStack = _rootStack(error) ?? stack;
    final dio = cause is DioException ? cause : null;

    final headline = message == null
        ? _describe(cause)
        : '$message: ${_describe(cause)}';

    final where = source ?? (dio == null ? null : _requestOf(dio));
    final errorType = _errorTypeOf(cause);

    return ClientErrorReport(
      kind: kind,
      message: _truncate(headline, maxMessageLength),
      errorType: errorType == null
          ? null
          : _truncate(errorType, maxErrorTypeLength),
      stackTrace: _trimStack(rootStack),
      source: where == null ? null : _truncate(where, maxSourceLength),
      httpMethod: dio?.requestOptions.method,
      httpStatus: dio?.response?.statusCode,
      occurredAt: DateTime.now(),
      fingerprint: clientErrorFingerprint(
        kind: kind,
        message: headline,
        source: where,
      ),
    );
  }

  /// Describes a transport failure the Dio interceptor saw.
  ///
  /// The source is `METHOD /redacted/path`, so two hits of one endpoint share
  /// a fingerprint whatever ids the URL carried.
  factory ClientErrorReport.fromDio(DioException error) {
    final headline = _describeDio(error);
    final where = _requestOf(error);

    return ClientErrorReport(
      kind: .network,
      message: _truncate(headline, maxMessageLength),
      errorType: error.type.name,
      stackTrace: _trimStack(error.stackTrace),
      source: _truncate(where, maxSourceLength),
      httpMethod: error.requestOptions.method,
      httpStatus: error.response?.statusCode,
      occurredAt: DateTime.now(),
      fingerprint: clientErrorFingerprint(
        kind: .network,
        message: headline,
        source: where,
      ),
    );
  }

  /// The server refuses anything longer with a 400 rather than storing it.
  static const int maxMessageLength = 1000;
  static const int maxStackTraceLength = 4000;
  static const int maxStackTraceLines = 30;
  static const int maxSourceLength = 255;
  static const int maxErrorTypeLength = 255;

  /// The stack of the root cause, when [error] is riverpod's wrapper.
  static StackTrace? _rootStack(Object error) {
    StackTrace? stack;
    var inner = error;

    while (inner is ProviderException) {
      stack = inner.stackTrace;
      inner = inner.exception;
    }

    return stack;
  }

  static String _describe(Object error) => switch (error) {
    final DioException dio => _describeDio(dio),
    // `Instance of 'StompException'` says nothing; the code does.
    StompException(:final code, :final message) =>
      message == null ? 'STOMP ${code.name}' : 'STOMP ${code.name}: $message',
    // `toString` goes on to quote an excerpt of the `source` — a response
    // body, when Dio failed to decode one — and no field here holds a body.
    FormatException(:final message) =>
      message.isEmpty ? 'FormatException' : 'FormatException: $message',
    _ => error.toString(),
  };

  /// Dio's own messages are paragraphs of advice; one line says as much.
  static String _describeDio(DioException error) => switch (error.type) {
    .badResponse => _describeStatus(error),
    .connectionTimeout => 'Connection timed out',
    .sendTimeout => 'Send timed out',
    .receiveTimeout => 'Receive timed out',
    .badCertificate => 'Certificate not approved',
    .connectionError => 'Connection error',
    .cancel => 'Request cancelled',
    .unknown => switch (error.error) {
      null => 'Transport failure: ${error.message ?? 'unknown'}',
      final cause => 'Transport failure: ${_describe(cause)}',
    },
  };

  static String _describeStatus(DioException error) {
    final code = apiErrorCodeOf(error);
    final status = 'HTTP ${error.response?.statusCode}';

    return code == null ? status : '$status $code';
  }

  static String _requestOf(DioException error) =>
      '${error.requestOptions.method} '
      '${redactPath(error.requestOptions.path)}';

  /// Explicit names for the types the app throws on purpose; a release build
  /// minifies `runtimeType`, which is why the fallback is last. Subtypes go
  /// before their supertypes. A plain string is a reason, not a type — a STOMP
  /// drop reports "closed" — so it names none.
  static String? _errorTypeOf(Object error) => switch (error) {
    final DioException dio => dio.type.name,
    StompException() => 'StompException',
    FlutterError() => 'FlutterError',
    AssertionError() => 'AssertionError',
    RangeError() => 'RangeError',
    ArgumentError() => 'ArgumentError',
    StateError() => 'StateError',
    TypeError() => 'TypeError',
    NoSuchMethodError() => 'NoSuchMethodError',
    UnimplementedError() => 'UnimplementedError',
    UnsupportedError() => 'UnsupportedError',
    ConcurrentModificationError() => 'ConcurrentModificationError',
    FormatException() => 'FormatException',
    TimeoutException() => 'TimeoutException',
    PlatformException() => 'PlatformException',
    String() => null,
    _ => error.runtimeType.toString(),
  };

  static String? _trimStack(StackTrace? stack) {
    if (stack == null) return null;

    final lines = stack
        .toString()
        .split('\n')
        .where((line) => line.isNotEmpty)
        .take(maxStackTraceLines);

    if (lines.isEmpty) return null;

    return _truncate(lines.join('\n'), maxStackTraceLength);
  }

  static String _truncate(String text, int max) {
    if (text.length <= max) return text;

    // Never end on the high half of a surrogate pair: the encoder would emit
    // a lone surrogate the server has to guess about.
    final last = text.codeUnitAt(max - 1);
    final cut = last >= 0xD800 && last <= 0xDBFF ? max - 1 : max;

    return text.substring(0, cut);
  }
}
