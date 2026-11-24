import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/fair_play/application/fair_play_consent_provider.dart';
import 'package:playchess2earn/src/features/fair_play/integration/widgets.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/enums/settings_enums.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/privacy_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_segmented.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fair_play_consent_fixture.dart';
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
        fairPlayConsentRepositoryProvider.overrideWithValue(
          FakeFairPlayConsentRepository(initial: consentedFixture),
        ),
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

/// Taps [label] in the [row]-th audience control, counted in section order:
/// challenges, messages, then the online status.
Future<void> _choose(
  WidgetTester tester, {
  required int row,
  required String label,
}) async {
  await tester.tap(
    find.descendant(
      of: find.byType(SettingsSegmented<AudiencePolicy>).at(row),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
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

  testWidgets('all three audiences are offered for all three disclosures', (
    tester,
  ) async {
    await _pump(tester);

    final segments = find.byType(SettingsSegmented<AudiencePolicy>);

    expect(segments, findsNWidgets(3));

    for (final label in [
      _t.audience.everyone,
      _t.audience.friends,
      _t.audience.nobody,
    ]) {
      expect(find.text(label), findsNWidgets(3));
    }
  });

  // Three controls over one object, each with its own `copyWith`: the kind of
  // wiring where a wrong field shows the player what they chose and tells the
  // server something else.
  testWidgets('choosing an audience saves that policy and no other', (
    tester,
  ) async {
    final repo = await _pump(tester);

    await _choose(tester, row: 0, label: _t.audience.nobody);

    expect(
      repo.saved.last,
      userSettingsFixture.copyWith(challengePolicy: .nobody),
    );

    await _choose(tester, row: 1, label: _t.audience.everyone);

    expect(
      repo.saved.last,
      userSettingsFixture.copyWith(
        challengePolicy: .nobody,
        messagePolicy: .everyone,
      ),
    );

    await _choose(tester, row: 2, label: _t.audience.nobody);

    expect(
      repo.saved.last,
      userSettingsFixture.copyWith(
        challengePolicy: .nobody,
        messagePolicy: .everyone,
        onlineVisibility: .nobody,
      ),
    );
  });

  testWidgets('the public-ratings switch is saved on its own', (tester) async {
    final repo = await _pump(tester);

    expect(find.text(_t.showRatings), findsOneWidget);

    await tester.tap(find.byType(SettingsToggle).first);
    await tester.pumpAndSettle();

    expect(repo.saved.single, userSettingsFixture.copyWith(showRatings: false));
  });

  testWidgets(
    'the promotion-winners switch is saved on its own and keeps the rest',
    (tester) async {
      final repo = await _pump(tester);

      expect(find.text(_t.showInPromoWinners), findsOneWidget);
      expect(find.text(_t.showInPromoWinnersDesc), findsOneWidget);

      await tester.tap(find.byKey(E2eKeys.settingsShowInPromoWinners));
      await tester.pumpAndSettle();

      expect(
        repo.saved.single,
        userSettingsFixture.copyWith(isShownInPromoWinners: true),
      );
    },
  );

  testWidgets('the fair-play consent can be seen and withdrawn from here '
      '(EG-825)', (tester) async {
    await _pump(tester);

    expect(find.byType(FairPlayConsentCard), findsOneWidget);
    expect(
      find.text(AppLocale.en.buildSync().fairPlay.settings.withdraw),
      findsOneWidget,
    );
  });
}
