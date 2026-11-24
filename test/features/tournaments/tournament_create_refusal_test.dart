import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/tournaments/domain/enums/tournament_create_refusal.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_refusals.dart';

DioException _refusal(String? code, {int statusCode = 400}) {
  final request = RequestOptions(path: '/tournaments');

  return DioException(
    requestOptions: request,
    response: Response<dynamic>(
      requestOptions: request,
      statusCode: statusCode,
      data: code == null
          ? <String, dynamic>{'message': 'nope'}
          : <String, dynamic>{'message': 'nope', 'error': code},
    ),
  );
}

/// Reads [tournamentCreateRefusalText] with a real translation context.
Future<String?> _textFor(
  WidgetTester tester,
  Object error, {
  String? brandName,
}) async {
  String? seen;

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Builder(
          builder: (context) {
            seen = tournamentCreateRefusalText(
              context,
              error,
              brandName: brandName,
            );

            return const SizedBox.shrink();
          },
        ),
      ),
    ),
  );

  return seen;
}

void main() {
  test('every code the backend stamps on a refused create maps to a value', () {
    // The wire strings are the contract: `ApiErrorCode.name` on the server,
    // carried in `ApiExceptionDto.error`. They live on the enum values so a
    // new value without one cannot compile.
    expect(TournamentCreateRefusal.values.map((v) => v.code).toList(), const [
      'SPONSOR_NOT_ALLOWED',
      'SPONSOR_NO_BILLING_MEMBER',
      'SPONSOR_CAMPAIGN_NOT_LIVE',
      'SPONSOR_BOOST_BELOW_MIN',
      'SPONSOR_BOOST_ABOVE_MAX',
      'SPONSOR_CAMPAIGN_BUDGET_EXCEEDED',
      'SPONSOR_INSUFFICIENT_FUNDS',
      'TOURNAMENT_INSUFFICIENT_FUNDS',
      'TOURNAMENT_DAILY_QUOTA',
      'SPONSOR_CAMPAIGN_CHANGED',
      'SPONSOR_YOUTH_CATEGORY',
      'SPONSOR_YOUTH_MONEY_MISSION',
      'SPONSOR_EVENT_AFTER_TERM',
    ]);
  });

  test('every code round-trips through fromCode', () {
    for (final refusal in TournamentCreateRefusal.values) {
      expect(TournamentCreateRefusal.fromCode(refusal.code), refusal);
    }
  });

  test('anything else is not this feature to explain', () {
    expect(TournamentCreateRefusal.fromCode(null), isNull);
    expect(TournamentCreateRefusal.fromCode('MAINTENANCE'), isNull);
    // The player's own limits are the responsible feature's sentence.
    expect(TournamentCreateRefusal.fromCode('RG_TIMEOUT_ACTIVE'), isNull);
  });

  testWidgets('a contribution over the cap is told so', (tester) async {
    expect(
      await _textFor(tester, _refusal('SPONSOR_BOOST_ABOVE_MAX')),
      t.tournaments.createRefused.sponsorBoostAboveMax,
    );
  });

  testWidgets('a youth event for a brand not carried for all ages names it', (
    tester,
  ) async {
    expect(
      await _textFor(
        tester,
        _refusal('SPONSOR_YOUTH_CATEGORY', statusCode: 403),
        brandName: 'NORDWING',
      ),
      "NORDWING can't sponsor a youth event: its category isn't approved for "
      'all ages.',
    );
  });

  testWidgets('a youth event on a campaign that pays money missions says so', (
    tester,
  ) async {
    expect(
      await _textFor(
        tester,
        _refusal('SPONSOR_YOUTH_MONEY_MISSION', statusCode: 403),
      ),
      "This campaign pays money for missions, so it can't back a youth event.",
    );
  });

  testWidgets('every refusal says something different', (tester) async {
    final seen = <String>{};

    for (final refusal in TournamentCreateRefusal.values) {
      final text = await _textFor(tester, _refusal(refusal.code));

      expect(text, isNotNull, reason: '${refusal.code} has no sentence');
      expect(text, isNotEmpty, reason: '${refusal.code} has an empty one');
      seen.add(text!);
    }

    expect(seen, hasLength(TournamentCreateRefusal.values.length));
  });

  testWidgets('an ordinary failure leaves the caller its own message', (
    tester,
  ) async {
    expect(await _textFor(tester, _refusal(null)), isNull);
    expect(await _textFor(tester, _refusal('RG_TIMEOUT_ACTIVE')), isNull);
    expect(await _textFor(tester, Exception('offline')), isNull);
  });
}
