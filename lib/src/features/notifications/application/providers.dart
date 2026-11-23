import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/lobby/integration/challenges.dart';
import 'package:playchess2earn/src/features/lobby/integration/lobby_adapter.dart';
import 'package:playchess2earn/src/features/messages/integration/messages_adapter.dart';
import 'package:playchess2earn/src/features/notifications/data/api/notifications_api.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_realtime_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/datasources/notifications_remote_datasource.dart';
import 'package:playchess2earn/src/features/notifications/data/repositories/notifications_repository_impl.dart';
import 'package:playchess2earn/src/features/notifications/domain/entities/notification.dart';
import 'package:playchess2earn/src/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/accept_notification_use_case.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/decline_notification_use_case.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/delete_notification_use_case.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/fetch_notifications_page_use_case.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/fetch_unread_notifications_count_use_case.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/mark_all_notifications_read_use_case.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/mark_notification_read_use_case.dart';
import 'package:playchess2earn/src/features/notifications/domain/usecases/watch_notifications_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/user/integration/appeal_adapter.dart';
import 'package:playchess2earn/src/features/user/integration/follows.dart';
import 'package:playchess2earn/src/features/user/integration/friends.dart';
import 'package:playchess2earn/src/features/user/integration/tribunal_adapter.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
NotificationsRepository notificationsRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return NotificationsRepositoryImpl(
    remoteDataSource: NotificationsRemoteDataSource(
      NotificationsApi(
        ref.read(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
      cancelToken: cancelToken,
    ),
    realtimeDataSource: (userId) => NotificationsRealtimeDataSource(
      ref.watch(
        authorizedStompChannelProvider('/topic/user/$userId/notifications'),
      ),
    ),
    // Under the user's own topic, so the server's subscribe rule for
    // `/topic/user/{id}/**` already covers it.
    removedIds: (userId) => ref
        .watch(
          authorizedStompChannelProvider(
            '/topic/user/$userId/notifications/removed',
          ),
        )
        .stream,
  );
}

@riverpod
AcceptNotificationUseCase acceptNotificationUseCase(Ref ref) =>
    AcceptNotificationUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
DeclineNotificationUseCase declineNotificationUseCase(Ref ref) =>
    DeclineNotificationUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
DeleteNotificationUseCase deleteNotificationUseCase(Ref ref) =>
    DeleteNotificationUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
WatchNotificationsUseCase watchNotificationsUseCase(Ref ref) =>
    WatchNotificationsUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
FetchNotificationsPageUseCase fetchNotificationsPageUseCase(Ref ref) =>
    FetchNotificationsPageUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
MarkNotificationReadUseCase markNotificationReadUseCase(Ref ref) =>
    MarkNotificationReadUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
MarkAllNotificationsReadUseCase markAllNotificationsReadUseCase(Ref ref) =>
    MarkAllNotificationsReadUseCase(
      repository: ref.read(notificationsRepositoryProvider),
    );

@riverpod
FetchUnreadNotificationsCountUseCase fetchUnreadNotificationsCountUseCase(
  Ref ref,
) => FetchUnreadNotificationsCountUseCase(
  repository: ref.read(notificationsRepositoryProvider),
);

/// How many notifications one page of the inbox feed holds. Matches the
/// backend's own default.
const notificationsPageSize = 30;

@riverpod
class NotificationsController extends _$NotificationsController {
  /// The highest feed page pulled in so far. Reset on every [build].
  int _page = 0;

  /// False once a page comes back short, so "load more" stops asking.
  bool _hasMore = true;

  bool get hasMore => _hasMore;

  Future<void> accept(Notification notification) => _optimistic(
    (list) => _without(list, notification),
    () => ref
        .read(acceptNotificationUseCaseProvider)
        .call(notification: notification),
    onSuccess: () {
      _refreshFriendsFor(notification);
      _refreshChallengesFor(notification);
    },
  );

  /// Accepts the recorded challenge [notification] invites to, through the
  /// lobby rather than the bell's own accept: the lobby's accept takes the
  /// seat's [screenCapable] declaration, which the bell's does not, and
  /// deletes the invite itself.
  ///
  /// The tile leaves the bell at once, as for [accept]. A failed accept puts
  /// it back and is rethrown, so the seat it was asked for lets its capture
  /// go and the bell can say why. Unlike [accept], it is made even while the
  /// bell has no list: the seat holds its capture for the game once this
  /// returns, so returning without the accept would hold it for a game the
  /// player was never seated at.
  Future<void> acceptRecordedChallenge(
    Notification notification, {
    bool? screenCapable,
  }) => _optimistic(
    (list) => _without(list, notification),
    () => acceptLobbyGame(
      ref,
      notification.lobbyGame!.id,
      screenCapable: screenCapable,
    ),
    onSuccess: () => _refreshChallengesFor(notification),
    isFailureRethrown: true,
  );

  Future<void> decline(Notification notification) => _optimistic(
    (list) => _without(list, notification),
    () => ref
        .read(declineNotificationUseCaseProvider)
        .call(notification: notification),
    onSuccess: () {
      _refreshFriendsFor(notification);
      _refreshChallengesFor(notification);
    },
  );

  Future<void> delete(Notification notification) => _optimistic(
    (list) => _without(list, notification),
    () => ref
        .read(deleteNotificationUseCaseProvider)
        .call(notification: notification),
  );

  /// Marks one notification read, leaving it in the list.
  ///
  /// Unlike [delete] this is not a dismissal — the row stays where it is and
  /// only loses its unread dot. Doing nothing when it is already read keeps a
  /// second tap from spending a request on a no-op.
  Future<void> markRead(Notification notification) {
    if (notification.read) return Future<void>.value();

    return _optimistic(
      (list) => _replace(list, notification.copyWith(read: true)),
      () => ref
          .read(markNotificationReadUseCaseProvider)
          .call(notification: notification),
    );
  }

  Future<void> markAllRead() => _optimistic(
    (list) =>
        _sorted(list.map((notification) => notification.copyWith(read: true))),
    () => ref.read(markAllNotificationsReadUseCaseProvider).call(),
  );

  /// Pulls the next page of history onto the end of the list.
  ///
  /// Not optimistic: there is nothing to show until the rows arrive, and a
  /// failure should leave the list exactly as it was rather than roll anything
  /// back. A short page means the end, so the button stops offering itself.
  Future<void> loadMore() async {
    final current = state.value;

    if (current == null || !_hasMore) return;

    final next = await _fetchPage(_page + 1);

    _hasMore = next.length >= notificationsPageSize;

    if (next.isEmpty) return;

    _page += 1;
    state = AsyncData(_mergeById(current, next));
  }

  /// Drop a still-open friend-request card from [requesterId] once the request
  /// is accepted/declined from another surface (friends list / profile). The
  /// backend already deletes the row server-side; this clears it from the live
  /// bell (and the unread badge) without waiting for a reload.
  void dismissFriendshipRequest(int requesterId) {
    final current = state.value;

    if (current == null) return;

    state = AsyncData(
      current
          .where(
            (notification) =>
                notification.type != .friendshipRequested ||
                notification.fromUser?.id != requesterId,
          )
          .toList()
          .lock,
    );
  }

  /// Drop a still-open challenge-invite card for [lobbyGameId] once the
  /// challenge is accepted/declined from another surface (the profile's
  /// challenges panel). The backend already deletes the row server-side; this
  /// clears it from the live bell without waiting for a reload.
  void dismissChallenge(String lobbyGameId) {
    final current = state.value;

    if (current == null) return;

    state = AsyncData(
      current
          .where(
            (notification) =>
                notification.type != .inviteToGame ||
                notification.lobbyGame?.id != lobbyGameId,
          )
          .toList()
          .lock,
    );
  }

  /// Merge a notification delivered out-of-band (an FCM push received while the
  /// app is foregrounded) into the live bell, deduped by id so it can't double a
  /// copy the STOMP stream also delivers.
  void mergeIncoming(Notification notification) {
    final current = state.value ?? List<Notification>.empty().lock;

    state = AsyncData(_mergeById(current, [notification].lock));
  }

  /// Apply [update] to the current list immediately, then run [action], rolling
  /// the list back if it fails. Removing or clearing a card must never replace
  /// the whole feed with a spinner or an error state — we stay in AsyncData, so
  /// a failed request only restores the affected item(s), never wipes the bell.
  ///
  /// A failure is swallowed once rolled back, unless [isFailureRethrown]: a
  /// caller whose own state hangs on the outcome must hear of it. Such a
  /// caller's [action] runs even before the list has come in, when there is
  /// nothing to update or roll back, since returning without it would read to
  /// that caller as success.
  Future<void> _optimistic(
    IList<Notification> Function(IList<Notification> list) update,
    Future<void> Function() action, {
    void Function()? onSuccess,
    bool isFailureRethrown = false,
  }) async {
    final previous = state.value;

    if (previous == null) {
      if (!isFailureRethrown) return;

      await action();
      onSuccess?.call();

      return;
    }

    state = AsyncData(update(previous));

    try {
      await action();

      onSuccess?.call();
    } catch (_) {
      // Roll back against the CURRENT list, not the captured snapshot, so a
      // notification that arrived over STOMP during the request survives.
      state = AsyncData(_mergeById(state.value ?? previous, previous));

      if (isFailureRethrown) rethrow;
    } finally {
      // The count is the server's, and it watches this list: the optimistic
      // update above made it ask again before the server had written
      // anything, so it got the old number and kept it — four tiles read, a
      // bell still saying 4 (EG-736). Told to ask again now that the request
      // has landed, or failed and been rolled back. Through a revision the
      // count watches rather than by invalidating it: the count depends on
      // this notifier, and Riverpod refuses the circle.
      if (ref.mounted) {
        ref.read(notificationsSettledRevisionProvider.notifier).bump();
      }
    }
  }

  IList<Notification> _without(
    IList<Notification> list,
    Notification toRemove,
  ) => list
      .where((notification) => notification.id != toRemove.id)
      .toList()
      .lock;

  IList<Notification> _mergeById(IList<Notification> a, IList<Notification> b) {
    final byId = {
      for (final notification in [...a, ...b]) notification.id: notification,
    };

    return _sorted(byId.values);
  }

  IList<Notification> _replace(
    IList<Notification> list,
    Notification updated,
  ) => _sorted(
    list.map(
      (notification) => notification.id == updated.id ? updated : notification,
    ),
  );

  /// Newest first, then by id.
  ///
  /// The list used to come out in whatever order the dedup map happened to
  /// iterate — seed rows first, then arrivals — which is only newest-first by
  /// accident and stops being so the moment history is paged in. The id
  /// tie-break keeps two notifications written in the same millisecond from
  /// swapping places between rebuilds.
  IList<Notification> _sorted(Iterable<Notification> notifications) {
    final sorted = notifications.toList()
      ..sort((a, b) {
        final byDate = b.createdAt.compareTo(a.createdAt);

        return byDate != 0 ? byDate : b.id.compareTo(a.id);
      });

    return sorted.lock;
  }

  /// One page of history, or an empty page if it cannot be reached.
  ///
  /// Deliberately fail-soft. History is an enrichment of the live stream, not a
  /// precondition for it: letting a failed page turn the whole provider into an
  /// AsyncError would replace a working bell — unread items and all — with an
  /// error card, which is strictly worse than the bell we had before history
  /// existed.
  Future<IList<Notification>> _fetchPage(int page) async {
    try {
      return await ref
          .read(fetchNotificationsPageUseCaseProvider)
          .call(page: page, size: notificationsPageSize);
    } catch (error, stack) {
      Logger(
        'NotificationsController',
      ).warning('Failed to load notifications page $page', error, stack);

      return List<Notification>.empty().lock;
    }
  }

  /// After accepting/declining a friend request from the bell, refetch the
  /// friends lists so the profile reflects the change without a manual reload.
  void _refreshFriendsFor(Notification notification) {
    if (notification.type == .friendshipRequested) {
      refreshFriends(ref);
      refreshFriendRequests(ref);
      refreshFriendStatus(ref);
    }
  }

  /// After accepting/declining a challenge invite from the bell, refetch the
  /// pending challenges so the profile's panel reflects the change without a
  /// manual reload.
  void _refreshChallengesFor(Notification notification) {
    if (notification.type == .inviteToGame) {
      refreshIncomingChallenges(ref);
    }
  }

  /// When a friendship notification first arrives over STOMP, refetch the
  /// affected list: an accepted reply means a new friend; an incoming request
  /// means a new pending request. Guarded by id so reconnect re-pushes (which
  /// resend the whole unread set) don't trigger repeated refetches.
  void _refreshFriendsForArrivals(
    IList<Notification> previous,
    IList<Notification> incoming,
  ) {
    final knownIds = previous.map((notification) => notification.id).toSet();
    final arrivals = incoming.where(
      (notification) => !knownIds.contains(notification.id),
    );

    if (arrivals.any(
      (notification) =>
          notification.type == .friendshipAccepted ||
          notification.type == .friendshipRemoved,
    )) {
      refreshFriends(ref);
      refreshFriendStatus(ref);
    }

    if (arrivals.any(
      (notification) => notification.type == .friendshipDeclined,
    )) {
      refreshFriendStatus(ref);
    }

    if (arrivals.any((notification) => notification.type == .directMessage)) {
      refreshMessages(ref);
    }

    if (arrivals.any(
      (notification) => notification.type == .friendshipRequested,
    )) {
      refreshFriendRequests(ref);
      refreshFriendStatus(ref);
    }

    if (arrivals.any((notification) => notification.type == .followed)) {
      refreshFollowCounts(ref);
    }

    if (arrivals.any((notification) => notification.type == .inviteToGame)) {
      refreshIncomingChallenges(ref);
    }

    // The answer to one of the viewer's own challenges: it is no longer
    // waiting, so it leaves "Waiting for an answer" and the players board.
    if (arrivals.any(
      (notification) =>
          notification.type == .gameAccepted ||
          notification.type == .gameDeclined,
    )) {
      refreshOutgoingChallenges(ref);
    }

    // The appeal screen otherwise sits on "in review" once every vote is in,
    // and an upheld appeal's lifted lock stays up until a reload.
    if (arrivals.any(
      (notification) => notification.type == .tribunalAppealDecided,
    )) {
      refreshDecidedAppeal(ref);
    }

    // The player has just been told a verdict landed; the Tribunal tab they
    // open next would otherwise show the decided case still awaiting review,
    // over a badge counting it.
    if (arrivals.any((notification) => notification.type == .tribunalVerdict)) {
      refreshAfterVerdict(ref);
    }

    if (arrivals.any(
      (notification) => notification.type == .tribunalCaseOpened,
    )) {
      refreshAfterCaseOpened(ref);
    }
  }

  /// Drops the rows the server takes back while the centre is open.
  ///
  /// The live topic only ever adds, so an invite whose challenge was
  /// withdrawn stayed on an open page with an Accept that could only fail,
  /// until a reload (EG-736). Only a repository that can say so is listened
  /// to.
  void _listenForRetractions(int userId) {
    // Read into an `Object`: the two interfaces are unrelated, so the check
    // has to be on a type that can be either.
    final Object repository = ref.read(notificationsRepositoryProvider);

    if (repository is! NotificationRetractions) return;

    final retractions = repository.watchRemovedForUser(userId).listen((ids) {
      final current = state.value;

      if (current == null || !ref.mounted) return;

      state = AsyncData(
        current
            .where((notification) => !ids.contains(notification.id))
            .toIList(),
      );

      // The count is the server's: asked again now that it has changed.
      ref.read(notificationsSettledRevisionProvider.notifier).bump();
    });

    ref.onDispose(retractions.cancel);
  }

  @override
  Stream<IList<Notification>> build() async* {
    final authUserAsync = ref.watch(currentUserProvider);

    yield List<Notification>.empty().lock;

    switch (authUserAsync) {
      case AsyncData(value: final authUser) when authUser != null:
        {
          // Keep the repository alive only for authenticated users. Anonymous
          // game viewers must not subscribe to /user/{id}/notifications.
          ref.watch(notificationsRepositoryProvider);

          _page = 0;

          // Seed from REST before listening. The STOMP topic only ever carries
          // what is still outstanding, so without this the bell opens on unread
          // items alone — and marking one read would make it vanish from the
          // list instead of just losing its dot.
          final seed = await _fetchPage(0);

          // A short first page means there is no history behind it, so the
          // "load older" affordance never appears on a three-item inbox.
          _hasMore = seed.length >= notificationsPageSize;

          yield seed;

          _listenForRetractions(authUser.id);

          yield* ref
              .read(watchNotificationsUseCaseProvider)
              .call(userId: authUser.id)
              .asyncMap((newNotifications) async {
                final previousNotifications = await future;

                // Dedup by id: the backend re-pushes the full unread set on every
                // STOMP (re)subscribe, so a blind concat would double tiles and
                // inflate the unread badge after any reconnect. Later entries win,
                // so a fresh push replaces the stale copy.
                final byId = {
                  for (final notification in [
                    ...previousNotifications,
                    ...newNotifications,
                  ])
                    notification.id: notification,
                };

                _refreshFriendsForArrivals(
                  previousNotifications,
                  newNotifications,
                );

                return _sorted(byId.values);
              });
        }
      default:
        yield List<Notification>.empty().lock;
    }
  }
}

/// The bell badge.
///
/// Asks the server rather than counting the loaded list: the feed the client
/// holds is only ever a prefix (one [notificationsPageSize] page until "load
/// older" is pressed), so a local count silently caps the badge at 30 no matter
/// how much is actually outstanding.
///
/// Re-derived on every change to the feed — that is what a mark-read, an
/// accept/decline, a clear and a fresh STOMP arrival all go through, and each
/// of them moves the number. Riverpod keeps the previous value visible while
/// the refetch is in flight, so the badge never blanks between the optimistic
/// list update and the server's answer.
///
/// Fails soft to the locally-visible count: a badge that is merely capped is
/// better than a bell that claims zero because one request did not land.
/// Counts the inbox actions that have finished on the server — a read, a
/// "mark all read", a dismissal, an answer to an invite.
///
/// The unread count watches it, so that it is asked for again after a write
/// has landed and not only when the list changed, which is before.
@Riverpod(keepAlive: true)
class NotificationsSettledRevision extends _$NotificationsSettledRevision {
  @override
  int build() => 0;

  void bump() => state += 1;
}

@riverpod
Future<int> unreadNotificationsCount(Ref ref) async {
  final notifications = ref.watch(notificationsControllerProvider);

  ref.watch(notificationsSettledRevisionProvider);

  final loadedUnread = switch (notifications) {
    AsyncData(value: final notifications) =>
      notifications.where((notification) => !notification.read).length,
    _ => 0,
  };

  // Anonymous viewers never hold a repository, and asking would 401. The feed
  // yields an empty AsyncData for them too, so signed-in-ness has to be read
  // from the session rather than inferred from the list.
  final isSignedIn = ref.watch(currentUserProvider).value != null;

  if (!isSignedIn) return 0;

  try {
    return await ref.read(fetchUnreadNotificationsCountUseCaseProvider).call();
  } catch (_) {
    return loadedUnread;
  }
}
