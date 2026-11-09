import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/application/test_money_admin_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/test_money_admin_repository.dart';
import 'package:playchess2earn/src/features/wallet/presentation/pages/admin_test_money_page.dart';

/// Test money for the stand (EG-709): an admin credits any account so staked
/// games can be played before deposits are live. Nobody else ever sees the
/// page, and a refusal reads as what the server meant.
void main() {
  testWidgets('a player who is not an administrator gets the not-found page', (
    tester,
  ) async {
    await _pump(tester, _FakeRepository(), isAdmin: false);

    expect(find.byType(NotFoundPage), findsOneWidget);
    expect(find.byKey(E2eKeys.adminTestMoneyCredit), findsNothing);
  });

  testWidgets('crediting an account says what it now has', (tester) async {
    final repository = _FakeRepository()..answer = 250;

    await _pump(tester, repository);
    await _credit(tester, nickname: ' anna ', amount: '250');

    expect(repository.credited, [('anna', 250.0)]);
    expect(find.text('Credited. anna now has \$250.00 available'), findsOne);
  });

  testWidgets('an unknown nickname reads as no such player', (tester) async {
    final repository = _FakeRepository()..failWith = 404;

    await _pump(tester, repository);
    await _credit(tester, nickname: 'nobody', amount: '10');

    expect(find.text('No player with that nickname'), findsOneWidget);
  });

  // The route does not exist while test credits are off: Spring's own 404,
  // not the "No user" one.
  testWidgets('a server with test money off says so', (tester) async {
    final repository = _FakeRepository()
      ..failWith = 404
      ..failBody = {'status': 404, 'error': 'Not Found'};

    await _pump(tester, repository);
    await _credit(tester, nickname: 'anna', amount: '10');

    expect(find.text('Test money is switched off on this server'), findsOne);
  });

  testWidgets('an empty nickname is not sent', (tester) async {
    final repository = _FakeRepository();

    await _pump(tester, repository);
    await _credit(tester, nickname: '  ', amount: '10');

    expect(repository.credited, isEmpty);
  });

  testWidgets('an amount that is not a positive number is not sent', (
    tester,
  ) async {
    final repository = _FakeRepository();

    await _pump(tester, repository);
    await _credit(tester, nickname: 'anna', amount: '-5');

    expect(repository.credited, isEmpty);
    expect(
      find.text('A positive amount, at most 10000, whole cents'),
      findsOneWidget,
    );
  });
}

Future<void> _credit(
  WidgetTester tester, {
  required String nickname,
  required String amount,
}) async {
  await tester.enterText(find.byKey(E2eKeys.adminTestMoneyNickname), nickname);
  await tester.enterText(find.byKey(E2eKeys.adminTestMoneyAmount), amount);
  await tester.tap(find.byKey(E2eKeys.adminTestMoneyCredit));
  await tester.pumpAndSettle();
}

Future<void> _pump(
  WidgetTester tester,
  _FakeRepository repository, {
  bool isAdmin = true,
}) async {
  tester.view.physicalSize = const Size(1000, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        testMoneyAdminRepositoryProvider.overrideWith((ref) => repository),
        currentUserProvider.overrideWith(
          (ref) async => User(id: 1, nickname: 'root', isAdmin: isAdmin),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: AdminTestMoneyPage()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

class _FakeRepository implements TestMoneyAdminRepository {
  final credited = <(String, double)>[];
  double answer = 0;
  int? failWith;
  Object? failBody;

  @override
  Future<double> credit({
    required String nickname,
    required double amountUsd,
  }) async {
    final status = failWith;

    if (status != null) {
      final options = RequestOptions(path: '/admin/test-money/credit');

      throw DioException(
        requestOptions: options,
        type: .badResponse,
        response: Response<Object?>(
          requestOptions: options,
          statusCode: status,
          data: failBody ?? {'code': status, 'message': "No user 'nobody'"},
        ),
      );
    }

    credited.add((nickname, amountUsd));

    return answer;
  }
}
