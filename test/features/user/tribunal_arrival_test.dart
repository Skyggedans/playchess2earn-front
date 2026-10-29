import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';

const _viewer = User(id: 7, email: 'juror@example.com', nickname: 'winged004');

/// The Tribunal reads, counting every one — what the test is really asking is
/// whether the screen asked the server again.
class _TribunalRepository implements TribunalRepository {
  var openCasesReads = 0;
  var countReads = 0;
  var archiveReads = 0;

  @override
  Future<List<TribunalCase>> getOpenCases() async {
    openCasesReads += 1;

    return const [];
  }

  @override
  Future<int> getOpenCaseCount() async {
    countReads += 1;

    return 0;
  }

  @override
  Future<TribunalArchivePage> getArchive({
    DateTime? from,
    String? after,
    int? size,
  }) async {
    archiveReads += 1;

    return const TribunalArchivePage(items: [], hasMore: false);
  }

  // getModeratorStatus is deliberately not stubbed: nothing here watches the
  // moderator status, so a call to it would mean the wrong read was refreshed,
  // and noSuchMethod says so by name.
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

/// The live notification feed: a STOMP stream the test pushes into, and a
/// history that keeps what was pushed, as the server's does.
class _LiveFeed implements NotificationsRepository {
  final pushes = StreamController<IList<Notification>>.broadcast();
  final _history = <Notification>[];

  void push(Notification notification) {
    _history.add(notification);
    pushes.add([notification].lock);
  }

  @override
  Future<IList<Notification>> fetchPage({
    required int page,
    required int size,
  }) async => page == 0 ? _history.lock : const IListConst([]);

  @override
  Stream<IList<Notification>> watchForUser(int userId) => pushes.stream;

  @override
  Future<int> fetchUnreadCount() async => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

/// Holds the feed and the three Tribunal reads open, as the Tribunal tab does
/// while the player is looking at it.
class _EagerTribunal extends ConsumerWidget {
  const _EagerTribunal();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(notificationsControllerProvider);
    ref.watch(openCasesProvider);
    ref.watch(openCaseCountProvider);
    ref.watch(verdictArchiveProvider);

    return const SizedBox.shrink();
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required _TribunalRepository tribunal,
  required _LiveFeed feed,
}) async {
  addTearDown(feed.pushes.close);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(_viewer)),
        tribunalRepositoryProvider.overrideWithValue(tribunal),
        notificationsRepositoryProvider.overrideWithValue(feed),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const _EagerTribunal(),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// One notification, as STOMP delivers it.
Future<void> _arrive(
  WidgetTester tester,
  _LiveFeed feed,
  Notification notification,
) async {
  feed.push(notification);

  await tester.pumpAndSettle();
}

Notification _verdict({int id = 71}) => Notification(
  id: id,
  type: .tribunalVerdict,
  createdAt: DateTime(2026, 10, 29, 14, 5),
  link: '/@me/tribunal',
);

Notification _caseOpened({int id = 72}) => Notification(
  id: id,
  type: .tribunalCaseOpened,
  createdAt: DateTime(2026, 10, 29, 14, 6),
  link: '/@me/tribunal',
);

void main() {
  /// The player is told in so many words that a verdict landed, and the list,
  /// the tab counter and the archive they then look at are yesterday's.
  testWidgets('an arriving verdict must re-read the cases, count and archive', (
    tester,
  ) async {
    final tribunal = _TribunalRepository();
    final feed = _LiveFeed();

    await _pump(tester, tribunal: tribunal, feed: feed);

    expect(tribunal.openCasesReads, 1);
    expect(tribunal.countReads, 1);
    expect(tribunal.archiveReads, 1);

    await _arrive(tester, feed, _verdict());

    expect(tribunal.openCasesReads, 2);
    expect(tribunal.countReads, 2);
    expect(tribunal.archiveReads, 2);
  });

  /// A newly opened case is one more row and one more on the badge; the
  /// archive is untouched by it, so it is not re-read.
  testWidgets('a newly opened case must re-read the cases and the count', (
    tester,
  ) async {
    final tribunal = _TribunalRepository();
    final feed = _LiveFeed();

    await _pump(tester, tribunal: tribunal, feed: feed);
    await _arrive(tester, feed, _caseOpened());

    expect(tribunal.openCasesReads, 2);
    expect(tribunal.countReads, 2);
    expect(tribunal.archiveReads, 1);
  });

  /// Reconnecting re-pushes every unread notification; one already handled
  /// must not set off another round of reads.
  testWidgets('a verdict pushed again on reconnect is not handled twice', (
    tester,
  ) async {
    final tribunal = _TribunalRepository();
    final feed = _LiveFeed();

    await _pump(tester, tribunal: tribunal, feed: feed);
    await _arrive(tester, feed, _verdict());

    final reads = tribunal.openCasesReads;

    await _arrive(tester, feed, _verdict());

    expect(tribunal.openCasesReads, reads);
  });
}
