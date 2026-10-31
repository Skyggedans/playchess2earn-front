import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/user_settings.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/notifications_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/settings_fixture.dart';

/// Sixteen switches, each with its own `copyWith` closure into a nested object
/// — the shape where a wrong cell is invisible: the UI flips the switch the
/// player pressed whatever the closure wrote, and the mistake only surfaces as
/// a notification that never arrives, or one that keeps arriving.
final _t = AppLocale.en.buildSync().settings.notifications;

const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

/// One cell's category: how to read its channels out of the matrix, and how to
/// write them back — in the order the section lays the rows out.
typedef _Category = (
  String label,
  ChannelPrefs Function(NotificationPrefs) read,
  NotificationPrefs Function(NotificationPrefs, ChannelPrefs) write,
);

final List<_Category> _categories = [
  (
    _t.types.yourMove.label,
    (n) => n.yourMove,
    (n, c) => n.copyWith(yourMove: c),
  ),
  (
    _t.types.friendChallenges.label,
    (n) => n.friendChallenges,
    (n, c) => n.copyWith(friendChallenges: c),
  ),
  (
    _t.types.friendsSocial.label,
    (n) => n.friendsSocial,
    (n, c) => n.copyWith(friendsSocial: c),
  ),
  (
    _t.types.tournamentStarting.label,
    (n) => n.tournamentStarting,
    (n, c) => n.copyWith(tournamentStarting: c),
  ),
  (
    _t.types.pairings.label,
    (n) => n.pairings,
    (n, c) => n.copyWith(pairings: c),
  ),
  (
    _t.types.stakeSettled.label,
    (n) => n.stakeSettled,
    (n, c) => n.copyWith(stakeSettled: c),
  ),
  (
    _t.types.depositsWithdrawals.label,
    (n) => n.depositsWithdrawals,
    (n, c) => n.copyWith(depositsWithdrawals: c),
  ),
  (
    _t.types.tribunal.label,
    (n) => n.tribunal,
    (n, c) => n.copyWith(tribunal: c),
  ),
];

Future<StubSettingsRepository> _pump(WidgetTester tester) async {
  final repo = StubSettingsRepository();

  // Tall enough for every row to be on screen: a tap on a row below the fold
  // lands on whatever is drawn there instead.
  await tester.binding.setSurfaceSize(const Size(900, 3000));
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
            body: SingleChildScrollView(child: NotificationsSection()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return repo;
}

void main() {
  testWidgets('the matrix draws a push and an email cell for every category', (
    tester,
  ) async {
    await _pump(tester);

    for (final category in _categories) {
      expect(find.text(category.$1), findsOneWidget);
    }

    // Sixteen cells plus the weekly digest below them.
    expect(find.byType(SettingsToggle), findsNWidgets(17));
  });

  testWidgets('every cell writes its own channel and leaves the rest alone', (
    tester,
  ) async {
    final repo = await _pump(tester);

    var expected = userSettingsFixture;

    for (final (index, category) in _categories.indexed) {
      final toggles = find.byType(SettingsToggle);

      for (final (offset, isPush) in const [(0, true), (1, false)]) {
        await tester.tap(toggles.at(index * 2 + offset));
        await tester.pumpAndSettle();

        final before = category.$2(expected.notifications);

        final after = isPush
            ? before.copyWith(push: !before.push)
            : before.copyWith(email: !before.email);

        expected = expected.copyWith(
          notifications: category.$3(expected.notifications, after),
        );

        expect(
          repo.saved.last,
          expected,
          reason:
              'the ${isPush ? 'push' : 'email'} cell of "${category.$1}" '
              'must write that cell and nothing else',
        );
      }
    }

    expect(repo.saved, hasLength(16));
  });

  testWidgets('the weekly digest is saved on its own', (tester) async {
    final repo = await _pump(tester);

    expect(find.text(_t.weeklyDigest), findsOneWidget);

    await tester.tap(find.byType(SettingsToggle).at(16));
    await tester.pumpAndSettle();

    expect(repo.saved.single, userSettingsFixture.copyWith(weeklyDigest: true));
  });
}
