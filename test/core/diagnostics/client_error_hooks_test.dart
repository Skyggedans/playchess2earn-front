import 'dart:ui';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_sink.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_hooks.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:talker/talker.dart';

class _RecordingSink implements ClientErrorSink {
  final List<ClientErrorReport> reports = [];

  @override
  void report(ClientErrorReport report) => reports.add(report);
}

DioException _notFound() {
  final options = RequestOptions(path: '/lobby');

  return DioException(
    requestOptions: options,
    type: .badResponse,
    response: Response<dynamic>(requestOptions: options, statusCode: 404),
  );
}

/// A container whose hooks are installed, with a quiet Talker so the chain
/// under test is exactly ours → whatever the test left in `FlutterError`.
({ProviderContainer container, _RecordingSink sink}) _harness({
  bool isTalkerReal = false,
}) {
  final sink = _RecordingSink();

  final container = ProviderContainer(
    overrides: [
      clientErrorSinkProvider.overrideWithValue(sink),
      if (!isTalkerReal)
        talkerProvider.overrideWithValue(
          Talker(settings: TalkerSettings(enabled: false)),
        ),
    ],
  );

  addTearDown(container.dispose);
  container.read(clientErrorHooksProvider);

  return (container: container, sink: sink);
}

void main() {
  late FlutterExceptionHandler? originalOnError;
  late ErrorCallback? originalPlatformOnError;

  setUp(() {
    originalOnError = FlutterError.onError;
    originalPlatformOnError = PlatformDispatcher.instance.onError;
  });

  tearDown(() {
    FlutterError.onError = originalOnError;
    PlatformDispatcher.instance.onError = originalPlatformOnError;
  });

  group('FlutterError.onError', () {
    test('reports a framework error and still calls the previous handler', () {
      final seenByPrevious = <FlutterErrorDetails>[];

      FlutterError.onError = seenByPrevious.add;

      final h = _harness();
      final details = FlutterErrorDetails(
        exception: StateError('boom'),
        stack: StackTrace.current,
        library: 'widgets library',
      );

      FlutterError.onError!(details);

      expect(seenByPrevious, [details]);
      expect(h.sink.reports, hasLength(1));

      final report = h.sink.reports.single;

      expect(report.kind, ClientErrorKind.flutter);
      expect(report.message, 'Bad state: boom');
      expect(report.errorType, 'StateError');
      expect(report.source, 'widgets library');
      expect(report.stackTrace, isNotNull);
    });

    /// The framework itself ignores silent errors in release — an image that
    /// failed to load is the environment, not the app.
    test('skips a silent error but still passes it on', () {
      final seenByPrevious = <FlutterErrorDetails>[];

      FlutterError.onError = seenByPrevious.add;

      final h = _harness();

      FlutterError.onError!(
        FlutterErrorDetails(exception: StateError('404'), silent: true),
      );

      expect(seenByPrevious, hasLength(1));
      expect(h.sink.reports, isEmpty);
    });

    test('works with no previous handler', () {
      FlutterError.onError = null;

      final h = _harness();

      FlutterError.onError!(FlutterErrorDetails(exception: StateError('x')));

      expect(h.sink.reports, hasLength(1));
    });

    test('dispose restores the previous handler', () {
      void previous(FlutterErrorDetails details) {}

      FlutterError.onError = previous;

      final h = _harness();

      expect(FlutterError.onError, isNot(same(previous)));

      h.container.dispose();

      expect(FlutterError.onError, same(previous));
    });

    /// Someone installed a handler after ours; taking it out on dispose would
    /// silently drop theirs too.
    test('dispose leaves a handler that is no longer ours alone', () {
      final h = _harness();

      void later(FlutterErrorDetails details) {}

      FlutterError.onError = later;
      h.container.dispose();

      expect(FlutterError.onError, same(later));
    });

    /// Talker replaces the handler outright and restores what it found on
    /// dispose; whichever of the two goes first, the end state is what the
    /// container found.
    test('coexists with the real Talker', () {
      void before(FlutterErrorDetails details) {}

      FlutterError.onError = before;

      final h = _harness(isTalkerReal: true);

      expect(FlutterError.onError, isNot(same(before)));

      FlutterError.onError!(FlutterErrorDetails(exception: StateError('x')));

      expect(h.sink.reports, hasLength(1));

      h.container.dispose();

      expect(FlutterError.onError, same(before));
    });
  });

  group('PlatformDispatcher.onError', () {
    test('reports an uncaught error as handled', () {
      PlatformDispatcher.instance.onError = null;

      final h = _harness();
      final handler = PlatformDispatcher.instance.onError;

      expect(handler, isNotNull);
      expect(handler!(StateError('async boom'), StackTrace.current), isTrue);

      final report = h.sink.reports.single;

      expect(report.kind, ClientErrorKind.uncaught);
      expect(report.message, 'Bad state: async boom');
      expect(report.source, isNull);
    });

    test('calls the previous handler', () {
      final seenByPrevious = <Object>[];

      PlatformDispatcher.instance.onError = (error, stack) {
        seenByPrevious.add(error);

        return true;
      };

      _harness();
      PlatformDispatcher.instance.onError!('x', StackTrace.empty);

      expect(seenByPrevious, ['x']);
    });

    test('dispose restores the previous handler', () {
      PlatformDispatcher.instance.onError = null;

      final h = _harness();

      h.container.dispose();

      expect(PlatformDispatcher.instance.onError, isNull);
    });
  });

  group('Logger.root.onRecord', () {
    test('reports a warning that carries an error', () {
      final h = _harness();

      Logger(
        'x',
      ).warning('Load failed', StateError('boom'), StackTrace.current);

      final report = h.sink.reports.single;

      expect(report.kind, ClientErrorKind.log);
      expect(report.message, 'Load failed: Bad state: boom');
      expect(report.errorType, 'StateError');
      expect(report.source, 'x');
      expect(report.stackTrace, isNotNull);
    });

    test('reports a severe record too', () {
      final h = _harness();

      Logger('x').severe('Load failed', StateError('boom'));

      expect(h.sink.reports, hasLength(1));
    });

    /// A 401 on sign-out or a 404 on an old page is a warning worth logging,
    /// not a defect worth a row.
    test('skips an expected error', () {
      final h = _harness();

      Logger('x').warning('Load failed', _notFound());

      expect(h.sink.reports, isEmpty);
    });

    test('skips a warning without an error', () {
      final h = _harness();

      Logger('x').warning('just saying');

      expect(h.sink.reports, isEmpty);
    });

    test('skips anything below warning', () {
      final h = _harness();

      Logger('x').info('Load failed', StateError('boom'));

      expect(h.sink.reports, isEmpty);
    });

    /// `livekit_client`'s own housekeeping: every room teardown that races a
    /// connection logs `[id] error during dispose: ...` with the error
    /// attached, from inside the SDK. It is one row per failed dispose, about
    /// code we do not own and cannot fix, for a room the user has already
    /// left — and on a call that reconnects a few times it is the loudest
    /// thing in the table.
    test('skips the livekit SDK own warnings', () {
      final h = _harness();

      Logger('livekit').warning(
        '[LocalParticipant] error during dispose: boom',
        StateError('boom'),
      );

      expect(h.sink.reports, isEmpty);
    });

    test('still reports what the livekit SDK calls severe', () {
      // The SDK's own line between housekeeping and a failure. A severe
      // record from it is a room that did not work, which is a defect.
      final h = _harness();

      Logger('livekit').severe('[WebSocket] did throw', StateError('boom'));

      expect(h.sink.reports, hasLength(1));
    });

    test('a warning from our own code is unaffected', () {
      final h = _harness();

      Logger('recording').warning('room failed', StateError('boom'));

      expect(h.sink.reports, hasLength(1));
    });

    test('dispose cancels the subscription', () {
      final h = _harness();

      h.container.dispose();
      Logger('x').warning('Load failed', StateError('boom'));

      expect(h.sink.reports, isEmpty);
    });
  });
}
