import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/privacy_section.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/settings_fixture.dart';

final _t = AppLocale.en.buildSync().settings.privacy;

const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

Future<StubSettingsRepository> _pump(WidgetTester tester) async {
  final repo = StubSettingsRepository();

  await tester.binding.setSurfaceSize(const Size(900, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _player),
        settingsRepositoryProvider.overrideWithValue(repo),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: PrivacySection()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return repo;
}

void main() {
  // What a viewer the policy excludes actually gets: `UserService.withPresence`
  // drops the whole presence object, and `presenceLabel` draws a null presence
  // as an empty string — pinned by presence_format_test. So they are told
  // nothing at all. "Others see you as offline" (what this row used to say)
  // and "Others see 'recently active' instead" (what the mockup says) are both
  // claims about a disclosure the platform does not make.
  testWidgets('the online-status row says what hiding it actually does', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text(_t.online), findsOneWidget);
    expect(find.text(_t.onlineDesc), findsOneWidget);
    expect(
      _t.onlineDesc.toLowerCase(),
      isNot(anyOf(contains('offline'), contains('recently active'))),
      reason: 'the row may not name a status the viewer is never shown',
    );
  });
}
