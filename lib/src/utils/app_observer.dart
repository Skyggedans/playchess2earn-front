import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:talker/talker.dart';

class AppObserver extends ProviderObserver {
  @override
  void didAddProvider(
    ProviderBase<Object?> provider,
    Object? value,
    ProviderContainer container,
  ) {
    if (provider.name == 'talkerProvider') {
      return;
    }

    container.read(talkerProvider).logTyped(
          TalkerLog(
            '$provider now has $value',
            // pen: _penFromColor(Colors.cyan),
            pen: AnsiPen()..blue(),
            title: '✨',
          ),
        );
  }

  @override
  void didDisposeProvider(
    ProviderBase<Object?> provider,
    ProviderContainer container,
  ) {
    if (provider.name == 'talkerProvider') {
      return;
    }

    container.read(talkerProvider).logTyped(
          TalkerLog(
            '$provider was disposed',
            // pen: _penFromColor(Colors.grey.shade300),
            pen: AnsiPen()..gray(),
            title: '💀',
          ),
        );
  }

  @override
  void didUpdateProvider(
    ProviderBase<Object?> provider,
    Object? previousValue,
    Object? newValue,
    ProviderContainer container,
  ) {
    if (provider.name == 'talkerProvider') {
      return;
    }

    container.read(talkerProvider).logTyped(
          TalkerLog(
            '$provider was $previousValue now $newValue',
            pen: AnsiPen()..green(),
            // pen: _penFromColor(Colors.green.shade700),
            title: '♻️',
          ),
        );
  }

  @override
  void providerDidFail(
    ProviderBase<Object?> provider,
    Object error,
    StackTrace stackTrace,
    ProviderContainer container,
  ) {
    if (provider.name == 'talkerProvider') {
      return;
    }

    container.read(talkerProvider).logTyped(
          TalkerLog(
            '$provider threw $error at $stackTrace',
            // pen: _penFromColor(Colors.red),
            pen: AnsiPen()..red(),
            title: '💥',
          ),
        );
  }

  AnsiPen _penFromColor(
    Color color, {
    bool bg = false,
  }) =>
      AnsiPen()
        ..rgb(
          r: color.red / 255,
          g: color.green / 255,
          b: color.green / 255,
          bg: bg,
        );
}
