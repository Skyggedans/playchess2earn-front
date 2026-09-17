import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/expected_errors.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:talker/talker.dart';

/// The reporting chain itself, down to the repository a flush builds. A
/// failure in it has nowhere to go but back into the chain, and is not the
/// kind of failure a report would help with.
const Set<String> _reportingProviders = {
  'clientErrorSinkProvider',
  'clientErrorHooksProvider',
  'clientErrorReporterProvider',
  'clientErrorRepositoryProvider',
  'sendClientErrorsUseCaseProvider',
};

base class AppObserver extends ProviderObserver {
  @override
  void didAddProvider(ProviderObserverContext context, Object? value) {
    if (context.provider.name == 'talkerProvider') return;

    context.container
        .read(talkerProvider)
        .logCustom(
          TalkerLog(
            '${context.provider} now has $value',
            pen: AnsiPen()..blue(),
            title: '✨',
          ),
        );
  }

  @override
  void didDisposeProvider(ProviderObserverContext context) {
    if (context.provider.name == 'talkerProvider') return;

    context.container
        .read(talkerProvider)
        .logCustom(
          TalkerLog(
            '${context.provider} was disposed',
            pen: AnsiPen()..gray(),
            title: '💀',
          ),
        );
  }

  @override
  void didUpdateProvider(
    ProviderObserverContext context,
    Object? previousValue,
    Object? newValue,
  ) {
    if (context.provider.name == 'talkerProvider') return;

    context.container
        .read(talkerProvider)
        .logCustom(
          TalkerLog(
            '${context.provider} was $previousValue now $newValue',
            pen: AnsiPen()..green(),
            title: '♻️',
          ),
        );
  }

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    if (context.provider.name == 'talkerProvider') return;

    context.container
        .read(talkerProvider)
        .logCustom(
          TalkerLog(
            '${context.provider} threw $error at $stackTrace',
            pen: AnsiPen()..red(),
            title: '💥',
          ),
        );

    // A dependent that watches a failed provider fails with riverpod's
    // wrapper around the root cause, which was reported when the root failed;
    // reporting the wrapper too would be one defect as N rows.
    if (error is ProviderException) return;

    // The Dio interceptor already saw it, and it knows the request.
    if (error is DioException) return;

    if (isExpectedClientError(error)) return;

    if (_reportingProviders.contains(context.provider.name)) return;

    context.container
        .read(clientErrorSinkProvider)
        .report(
          ClientErrorReport.fromError(
            .provider,
            error,
            stackTrace,
            source: context.provider.name ?? '${context.provider}',
          ),
        );
  }
}
