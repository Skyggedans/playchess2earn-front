import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby_filter.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_board.dart';
import 'package:playchess2earn/src/features/lobby/presentation/widgets/lobby_skeleton.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';

/// A lobby whose first page never arrives.
class _SlowRepository implements LobbyRepository {
  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
    LobbyFilter? filter,
  }) => Completer<Lobby>().future;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

void main() {
  // EG-733: the first thing on the home page was a spinner in an empty box,
  // which then jumped to a table. The rows' own shape holds the place instead.
  testWidgets('a lobby still loading draws the shape of its rows', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1100, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authorizedDioProvider.overrideWith((ref) => Dio()),
          lobbyRepositoryProvider.overrideWith((ref) => _SlowRepository()),
          currentUserProvider.overrideWith((ref) async => null),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: LobbyBoard(balance: 100, onAddFunds: (_) {}),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(LobbySkeleton), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    // Still, on purpose: nothing here keeps the page drawing frames.
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
