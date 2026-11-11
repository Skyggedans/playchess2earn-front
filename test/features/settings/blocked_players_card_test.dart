import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/blocked_players_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/block_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/block.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/block_repository.dart';

final _t = AppLocale.en.buildSync().settings.privacy.blocked;

class _FakeBlockRepository implements BlockRepository {
  _FakeBlockRepository({this.isFailing = false});

  final bool isFailing;
  final _blocked = <int>{3};
  final calls = <String>[];

  @override
  Future<List<BlockedUser>> blocked() async => isFailing
      ? throw Exception('offline')
      : [
          for (final id in _blocked)
            BlockedUser(id: id, nickname: 'troll', rating: 1400),
        ];

  @override
  Future<void> block({required int userId}) async {}

  @override
  Future<void> unblock({required int userId}) async {
    calls.add('unblock $userId');
    _blocked.remove(userId);
  }
}

Future<_FakeBlockRepository> _pump(
  WidgetTester tester, {
  bool isFailing = false,
}) async {
  final repository = _FakeBlockRepository(isFailing: isFailing);

  await tester.pumpWidget(
    ProviderScope(
      // A failed read stays failed: retried, it would sit as a spinner.
      retry: (retryCount, error) => null,
      overrides: [
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 1, email: 'me@test', nickname: 'me'),
        ),
        blockRepositoryProvider.overrideWithValue(repository),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: BlockedPlayersCard()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return repository;
}

/// EG-734: a block is made on a profile nobody goes back to, so the way to
/// undo one lives with the other answers to "who can reach me".
void main() {
  testWidgets('a blocked player is listed and can be unblocked from here', (
    tester,
  ) async {
    final repository = await _pump(tester);

    expect(find.text('troll'), findsOneWidget);

    await tester.tap(find.text(_t.unblock));
    await tester.pumpAndSettle();

    expect(repository.calls, ['unblock 3']);
    expect(find.text('troll'), findsNothing);
    expect(find.text(_t.empty), findsOneWidget);
  });

  testWidgets('a list that failed to load does not claim nobody is blocked', (
    tester,
  ) async {
    await _pump(tester, isFailing: true);

    expect(find.text(_t.loadError), findsOneWidget);
    expect(find.text(_t.empty), findsNothing);
  });
}
