import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/recording/integration/capture_adapter.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';

import '../../support/fake_capture.dart';

const _howToAllow =
    "Allow access for this site in your browser's site settings, then try "
    'again.';

const _wholeScreenOnly = 'Share your entire screen, not a tab or a window.';

const _fullTableHeld =
    'You already have a recorded game open. Finish or cancel it to start '
    'another.';

/// Reads [read] with a real translation context.
Future<T> _read<T>(
  WidgetTester tester,
  T Function(BuildContext context) read,
) async {
  late T seen;

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Builder(
          builder: (context) {
            seen = read(context);

            return const SizedBox.shrink();
          },
        ),
      ),
    ),
  );

  return seen;
}

Future<String> _refusalText(WidgetTester tester, CaptureRefusal refusal) =>
    _read(tester, (context) => captureRefusalText(context, refusal));

DioException _coded(int status, String code) {
  final request = RequestOptions(path: '/lobby');

  return DioException(
    requestOptions: request,
    type: .badResponse,
    response: Response<dynamic>(
      requestOptions: request,
      statusCode: status,
      data: <String, dynamic>{'error': code, 'message': 'nope'},
    ),
  );
}

void main() {
  testWidgets('one missing source is named on its own', (tester) async {
    expect(
      await _refusalText(tester, const CaptureRefusal(missing: {.camera})),
      'This game requires camera. $_howToAllow',
    );
  });

  testWidgets('missing sources are named camera, screen and microphone', (
    tester,
  ) async {
    // Named in the order the form draws them, whatever order they were missed
    // in — the set below is deliberately given the other way round.
    expect(
      await _refusalText(
        tester,
        const CaptureRefusal(missing: {.microphone, .screen, .camera}),
      ),
      'This game requires camera, screen and microphone. $_howToAllow',
    );

    expect(
      await _refusalText(
        tester,
        const CaptureRefusal(missing: {.microphone, .screen}),
      ),
      'This game requires screen and microphone. $_howToAllow',
    );
  });

  testWidgets('a tab or a window gets its own sentence', (tester) async {
    expect(
      await _refusalText(
        tester,
        const CaptureRefusal(missing: {.screen}, isWrongSurface: true),
      ),
      _wholeScreenOnly,
    );
  });

  testWidgets('a tab or a window among other missing sources is said too', (
    tester,
  ) async {
    expect(
      await _refusalText(
        tester,
        const CaptureRefusal(
          missing: {.screen, .microphone},
          isWrongSurface: true,
        ),
      ),
      'This game requires screen and microphone. $_howToAllow '
      '$_wholeScreenOnly',
    );
  });

  testWidgets('a table already held says so', (tester) async {
    expect(
      await _refusalText(tester, const CaptureRefusal(isTableHeld: true)),
      _fullTableHeld,
    );
  });

  testWidgets('only FULL_TABLE_HELD from the server is recognised', (
    tester,
  ) async {
    expect(
      await _read(
        tester,
        (context) => fullTableHeldText(context, fullTableHeldError()),
      ),
      _fullTableHeld,
    );

    expect(
      await _read(
        tester,
        (context) => fullTableHeldText(context, _coded(400, 'RG_STAKE_LIMIT')),
      ),
      isNull,
    );

    expect(
      await _read(
        tester,
        (context) => fullTableHeldText(context, Exception('offline')),
      ),
      isNull,
    );
  });
}
