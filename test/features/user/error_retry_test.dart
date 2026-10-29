import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/referral_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/referrals_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/tribunal_tab.dart';

const _user = User(id: 1, email: 'me@example.com', nickname: 'me');

/// A card that failed to load used to be a bare muted line: the only way out of
/// a dropped connection was closing the tab and opening it again. These pin that
/// the button is there AND that pressing it asks the server again — a retry that
/// re-renders the same cached failure is decoration.
/// Everything below the scope. The scope itself is built inline in each test:
/// riverpod's `Override` type is not exported to app code, so a shared helper
/// cannot name the list it would take.
Widget _app(Widget child) => TranslationProvider(
  child: MaterialApp(
    theme: darkTheme,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: AppLocaleUtils.supportedLocales,
    home: Scaffold(
      body: SingleChildScrollView(child: SizedBox(width: 460, child: child)),
    ),
  ),
);

void main() {
  testWidgets('the referrals tab offers a retry and it re-asks the server', (
    tester,
  ) async {
    var calls = 0;

    await tester.pumpWidget(
      ProviderScope(
        // Riverpod retries a failed provider on its own, which would resolve
        // the error branch before it could be looked at.
        retry: (retryCount, error) => null,
        overrides: [
          referralSummaryProvider.overrideWith((ref) {
            calls += 1;

            return Future.error(Exception('offline'));
          }),
        ],
        child: _app(const ReferralsTab(userId: 1)),
      ),
    );

    await tester.pumpAndSettle();

    expect(calls, 1);
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(calls, 2);
  });

  testWidgets('the tribunal case list offers one too', (tester) async {
    var calls = 0;

    await tester.pumpWidget(
      ProviderScope(
        retry: (retryCount, error) => null,
        overrides: [
          currentUserProvider.overrideWith((ref) async => _user),
          openCasesProvider.overrideWith((ref) {
            calls += 1;

            return Future<List<TribunalCase>>.error(Exception('offline'));
          }),
          verdictArchiveProvider.overrideWith(
            () => _StubArchive(const <TribunalResolvedCase>[]),
          ),
          moderatorStatusProvider.overrideWith(
            (ref) => Completer<TribunalModeratorStatus>().future,
          ),
        ],
        child: _app(const TribunalTab()),
      ),
    );

    await tester.pump();
    await tester.pump();

    expect(calls, 1);
    expect(find.text('Try again'), findsOneWidget);

    await tester.ensureVisible(find.text('Try again'));
    await tester.pump();
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();

    expect(calls, 2);
  });
}

/// One fixed page, so the paged notifier can be overridden with a known
/// answer and nothing asks for a second one (EG-657).
class _StubArchive extends VerdictArchive {
  _StubArchive(this._cases);

  final List<TribunalResolvedCase> _cases;

  @override
  Future<TribunalArchivePage> build() async =>
      TribunalArchivePage(items: _cases, hasMore: false);
}
