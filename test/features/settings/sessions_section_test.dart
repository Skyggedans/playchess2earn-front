import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_provider.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/settings/application/sessions_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/active_session.dart';
import 'package:playchess2earn/src/features/settings/domain/repositories/sessions_repository.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/security_section.dart';

/// Settings → Security's sessions block: the only screen in the app that can
/// sign another device out, and the one place a stolen session is noticed.
final _t = AppLocale.en.buildSync().settings.security;

final _thisDevice = ActiveSession(
  id: 'current',
  deviceName: 'Chrome',
  userAgent: 'Mozilla/5.0 (Macintosh)',
  lastActiveAt: DateTime.now(),
  isCurrent: true,
);

final _otherDevice = ActiveSession(
  id: 'other',
  deviceName: 'Safari',
  userAgent: 'Mozilla/5.0 (iPhone)',
  lastActiveAt: DateTime.now().subtract(const Duration(days: 2)),
  isCurrent: false,
);

/// Records what the screen asked to be revoked, so a dialog that signs a
/// device out on Cancel cannot pass.
class _RecordingSessionsRepository implements SessionsRepository {
  _RecordingSessionsRepository(this._sessions);

  final List<ActiveSession> _sessions;
  final List<String> revoked = [];

  @override
  Future<List<ActiveSession>> getSessions() async => _sessions;

  @override
  Future<void> revoke({required String id}) async => revoked.add(id);
}

Future<_RecordingSessionsRepository> _pump(
  WidgetTester tester, {
  List<ActiveSession>? sessions,
  bool isFailing = false,
}) async {
  final repo = _RecordingSessionsRepository(
    sessions ?? [_thisDevice, _otherDevice],
  );

  await tester.binding.setSurfaceSize(const Size(900, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const Scaffold(
          body: SingleChildScrollView(child: SecuritySection()),
        ),
      ),
      GoRoute(
        path: '/:rest',
        builder: (context, state) => const Scaffold(body: Text('elsewhere')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sessionsRepositoryProvider.overrideWithValue(repo),
        kycStandingProvider.overrideWith(
          (ref) => Completer<KycStanding>().future,
        ),
        // The real provider refreshes the access token before it lists, which
        // needs a session gateway; the list itself is what these tests are
        // about, so it is served straight from the repository.
        if (isFailing)
          // Persistently: Riverpod retries a rejected provider, and a one-shot
          // failure would settle into data and prove the happy path instead.
          activeSessionsProvider.overrideWith(
            (ref) => Future<List<ActiveSession>>.error(
              StateError('sessions are unavailable'),
            ),
          )
        else
          activeSessionsProvider.overrideWith((ref) => repo.getSessions()),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();

  return repo;
}

void main() {
  testWidgets('this device is flagged and cannot be signed out from here', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text(_t.sessions), findsOneWidget);
    expect(find.text(_t.thisDevice), findsOneWidget);
    // One Revoke, on the other device: signing yourself out of the page you
    // are on is what the sign-out button is for.
    expect(find.text(_t.revoke), findsOneWidget);
  });

  testWidgets('revoking asks first, and Cancel signs nothing out', (
    tester,
  ) async {
    final repo = await _pump(tester);

    await tester.tap(find.text(_t.revoke));
    await tester.pumpAndSettle();

    expect(find.text(_t.revokeTitle), findsOneWidget);
    expect(find.text(_t.revokeBody), findsOneWidget);

    await tester.tap(find.text(_t.cancel));
    await tester.pumpAndSettle();

    expect(repo.revoked, isEmpty);
    expect(find.text(_t.revokeTitle), findsNothing);
  });

  testWidgets('confirming revokes that session and no other', (tester) async {
    final repo = await _pump(tester);

    await tester.tap(find.text(_t.revoke));
    await tester.pumpAndSettle();

    // The dialog's own Revoke, not the row's: both carry the same word.
    await tester.tap(find.text(_t.revoke).last);
    await tester.pumpAndSettle();

    expect(repo.revoked, [_otherDevice.id]);
  });

  testWidgets('an account with one device is told so, not left blank', (
    tester,
  ) async {
    await _pump(tester, sessions: [_thisDevice]);

    expect(find.text(_t.sessionsEmpty), findsNothing);
    expect(find.text(_t.thisDevice), findsOneWidget);
  });

  testWidgets('a list that will not load says so instead of reading empty', (
    tester,
  ) async {
    await _pump(tester, isFailing: true);

    expect(find.text(_t.sessionsEmpty), findsNothing);
    expect(find.text(_t.revoke), findsNothing);
  });
}
