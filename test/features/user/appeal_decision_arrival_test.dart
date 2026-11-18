import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart' hide Notification;
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/application/reputation_provider.dart';
import 'package:playchess2earn/src/features/user/application/tribunal_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/account_lock.dart';
import 'package:playchess2earn/src/features/user/domain/entities/appeal_attachment.dart';
import 'package:playchess2earn/src/features/user/domain/entities/reputation.dart';
import 'package:playchess2earn/src/features/user/domain/entities/tribunal.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/tribunal_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/pages/appeal_page.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

const _caseId = 1531;

final _lockedUser = User(
  id: 7,
  email: 'a@example.com',
  nickname: 'winged004',
  lock: AccountLock(
    reason: 'Engine assistance confirmed by Tribunal',
    lockedAt: DateTime(2026, 6, 12, 21, 40),
    caseId: _caseId,
  ),
);

AppealState _inReview() => AppealState(
  originalCaseId: _caseId,
  canAppeal: false,
  blockedBy: .alreadyAppealed,
  minStatementChars: 40,
  appealCaseId: 1600,
  appealStatus: .open,
  appealFiledAt: DateTime(2026, 6, 13, 14, 2),
  appealVotesIn: 0,
  appealVotesNeeded: 4,
);

AppealState _upheld() => _inReview().copyWith(
  appealStatus: .resolved,
  appealVotesIn: 4,
  appealOutcome: .notGuilty,
  overturnedAt: DateTime(2026, 6, 16, 9, 12),
);

/// The appeal as the server has it: in review on the first read, decided on
/// every read after that — which is only ever seen if somebody reads again.
class _AppealRepository implements TribunalRepository {
  var reads = 0;

  @override
  Future<AppealState> getAppealState({required int caseId}) async {
    reads += 1;

    return reads == 1 ? _inReview() : _upheld();
  }

  /// The review screen lists the appeal's files (EG-783); this one has none.
  @override
  Future<AppealAttachments> getAppealAttachments({
    required int appealCaseId,
  }) async => const AppealAttachments(
    attachments: [],
    maxFiles: 5,
    maxFileBytes: 10 * 1024 * 1024,
    acceptedContentTypes: [],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    '${invocation.memberName} is not part of this test',
  );
}

/// The live notification feed: a STOMP stream the test pushes into, and a
/// history that keeps what was pushed, as the server's does — so a feed read
/// again after the session is re-read already knows the decision.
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

/// The signed-in session, read through the auth controller as the app reads
/// it, counting every read.
class _Session extends AuthController {
  _Session(this._onRead);

  final void Function() _onRead;

  @override
  FutureOr<User?> build() {
    _onRead();

    return _lockedUser;
  }
}

/// Keeps the feed alive, as the app's eager initialisation does on every
/// screen — the lockout and the appeal screen included.
class _EagerFeed extends ConsumerWidget {
  const _EagerFeed({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(notificationsControllerProvider);

    return child;
  }
}

Future<void> _pump(
  WidgetTester tester, {
  required _AppealRepository appeals,
  required _LiveFeed feed,
  required void Function() onSessionRead,
}) async {
  addTearDown(feed.pushes.close);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authControllerProvider.overrideWith(() => _Session(onSessionRead)),
        currentUserProvider.overrideWith(
          (ref) => ref.watch(authControllerProvider.future),
        ),
        tribunalRepositoryProvider.overrideWithValue(appeals),
        notificationsRepositoryProvider.overrideWithValue(feed),
        myAppealProvider.overrideWith((ref) => Future.value(null)),
        archivedCaseProvider(1600).overrideWith(
          (ref) => Future.value(
            TribunalResolvedCase(
              id: 1600,
              type: .engineAssistance,
              title: 'Engine assistance',
              accused: 'winged004',
              resolvedAt: DateTime(2026, 6, 16, 9, 12),
              verdict: .notGuilty,
              penaltySummary: '',
              agree: 4,
              total: 4,
              panel: const [],
              appealOfCaseId: _caseId,
            ),
          ),
        ),
        reputationProvider(7).overrideWith(
          (ref) => Future.value(
            const Reputation(score: 92, band: .excellent, trend: []),
          ),
        ),
        walletBalanceProvider.overrideWith(
          (ref) => Future.value(
            const WalletBalance(
              availableUsd: 69.5,
              pendingUsd: 0,
              currency: 'USD',
            ),
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const _EagerFeed(child: AppealPage()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// The server's word that the fresh panel has decided, as STOMP delivers it.
Future<void> _decide(WidgetTester tester, _LiveFeed feed) async {
  feed.push(
    Notification(
      id: 91,
      type: .tribunalAppealDecided,
      createdAt: DateTime(2026, 6, 16, 9, 12),
      link: '/appeal',
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  /// The page used to sit on "in review" after every vote was in: nothing read
  /// the appeal again, and going to `/appeal` from `/appeal` re-reads nothing.
  testWidgets('a decision that arrives live replaces the review', (
    tester,
  ) async {
    final appeals = _AppealRepository();
    final feed = _LiveFeed();

    await _pump(tester, appeals: appeals, feed: feed, onSessionRead: () {});

    expect(find.text('Your appeal is in review'), findsOneWidget);
    expect(appeals.reads, 1);

    await _decide(tester, feed);

    expect(appeals.reads, 2);
    expect(find.text('The panel agreed with you'), findsOneWidget);
    expect(find.text('Your appeal is in review'), findsNothing);
  });

  /// An upheld appeal lifts the lock on the server; the session here keeps it
  /// until it is read again, and the lock gate would keep the lockout up.
  testWidgets('a decision that arrives live re-reads the session', (
    tester,
  ) async {
    var sessionReads = 0;
    final feed = _LiveFeed();

    await _pump(
      tester,
      appeals: _AppealRepository(),
      feed: feed,
      onSessionRead: () => sessionReads += 1,
    );

    expect(sessionReads, 1);

    await _decide(tester, feed);

    expect(sessionReads, 2);
  });

  /// Reconnecting re-pushes every unread notification; the decision already
  /// handled must not set off another round of reads.
  testWidgets('a decision pushed again on reconnect is not handled twice', (
    tester,
  ) async {
    final appeals = _AppealRepository();
    final feed = _LiveFeed();

    await _pump(tester, appeals: appeals, feed: feed, onSessionRead: () {});
    await _decide(tester, feed);

    final reads = appeals.reads;

    await _decide(tester, feed);

    expect(appeals.reads, reads);
  });
}
