import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/core/utils/providers/talker.dart';
import 'package:talker/talker.dart';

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
  }
}
