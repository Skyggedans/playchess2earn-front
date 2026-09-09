import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/profile_section.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/profile_actions_provider.dart';
import 'package:playchess2earn/src/features/user/application/providers.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/user_repository.dart';

const _user = User(
  id: 1,
  email: 'me@example.com',
  nickname: 'susanin',
  bio: 'plays the London',
);

/// Refuses every profile write. Persistently, because Riverpod retries a
/// provider that threw once and the branch under test would never be reached.
class _RefusingUserRepository implements UserRepository {
  var updates = 0;

  @override
  Future<void> update({
    required String nickname,
    String? country,
    String? bio,
    String? firstName,
    String? lastName,
  }) async {
    updates += 1;

    throw Exception('offline');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('${invocation.memberName} is out of scope here');
}

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  required UserRepository repository,
  Object? currentUserFailure,
}) async {
  final container = ProviderContainer(
    retry: (retryCount, error) => null,
    overrides: [
      userUserRepositoryProvider.overrideWithValue(repository),
      currentUserProvider.overrideWith((ref) async {
        if (currentUserFailure != null) throw currentUserFailure;

        return _user;
      }),
    ],
  );

  addTearDown(container.dispose);

  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: ProfileSection()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return container;
}

void main() {
  testWidgets('an autosave the server refuses bumps the failure tick', (
    tester,
  ) async {
    // save() runs from a Timer, so nothing was there to catch what it threw:
    // the edit was lost and not one of the two ticks moved.
    final repository = _RefusingUserRepository();
    final container = await _pump(tester, repository: repository);

    await tester.enterText(find.byType(TextField).last, 'plays the Caro-Kann');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(repository.updates, 1);
    expect(container.read(settingsSaveFailedTickProvider), 1);
    expect(container.read(settingsSavedTickProvider), 0);
  });

  testWidgets('a profile that will not load offers a retry, not a spinner', (
    tester,
  ) async {
    // `.value` is null in loading AND in error, so the section used to spin for
    // ever on a refused /user/@me.
    await _pump(
      tester,
      repository: _RefusingUserRepository(),
      currentUserFailure: Exception('offline'),
    );

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text("Can't load settings"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
