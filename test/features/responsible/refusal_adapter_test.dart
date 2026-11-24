import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/responsible/domain/enums/responsible_refusal.dart';
import 'package:playchess2earn/src/features/responsible/integration/refusal_adapter.dart';

DioException _refusal(String? code) {
  final request = RequestOptions(path: '/lobby');

  return DioException(
    requestOptions: request,
    response: Response<dynamic>(
      requestOptions: request,
      statusCode: 423,
      data: code == null
          ? <String, dynamic>{'message': 'nope'}
          : <String, dynamic>{'message': 'nope', 'error': code},
    ),
  );
}

/// Reads [responsibleRefusalText] with a real translation context.
Future<String?> _textFor(WidgetTester tester, Object error) async {
  String? seen;

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Builder(
          builder: (context) {
            seen = responsibleRefusalText(context, error);

            return const SizedBox.shrink();
          },
        ),
      ),
    ),
  );

  return seen;
}

void main() {
  test('every backend code the feature reserves maps to a value', () {
    // The wire strings are the contract. They live on the enum values so a new
    // value without one cannot compile — and these are the five that were
    // arriving at a client which read none of them.
    expect(ResponsibleRefusal.values.map((v) => v.code).toList(), const [
      'RG_DEPOSIT_LIMIT',
      'RG_STAKE_LIMIT',
      'RG_LOSS_LIMIT',
      'RG_TIMEOUT_ACTIVE',
      'RG_SELF_EXCLUDED',
    ]);
  });

  test('anything else is not this feature to explain', () {
    expect(ResponsibleRefusal.fromCode(null), isNull);
    expect(ResponsibleRefusal.fromCode('MAINTENANCE'), isNull);
    expect(ResponsibleRefusal.fromCode('REPUTATION_STAKE_CAP'), isNull);
  });

  testWidgets('a timed-out player is told about their timeout', (tester) async {
    expect(
      await _textFor(tester, _refusal('RG_TIMEOUT_ACTIVE')),
      'Your timeout is still running — money games are paused until it ends.',
    );
  });

  testWidgets('the five refusals say five different things', (tester) async {
    final seen = <String>{};

    for (final refusal in ResponsibleRefusal.values) {
      final text = await _textFor(tester, _refusal(refusal.code));

      expect(text, isNotNull);
      seen.add(text!);
    }

    expect(seen, hasLength(ResponsibleRefusal.values.length));
  });

  testWidgets('an ordinary failure leaves the caller its own message', (
    tester,
  ) async {
    // A stake cap the player's REPUTATION sets shares the status and is a
    // different sentence entirely — it must not be answered here.
    expect(await _textFor(tester, _refusal(null)), isNull);
    expect(await _textFor(tester, _refusal('REPUTATION_STAKE_CAP')), isNull);
    expect(await _textFor(tester, Exception('offline')), isNull);
  });
}
