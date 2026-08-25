import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/chat/data/api/chat_api.dart';
import 'package:playchess2earn/src/features/chat/data/chat_room_transport.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_realtime_datasource.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_remote_datasource.dart';
import 'package:playchess2earn/src/features/chat/data/repositories/chat_report_repository_impl.dart';
import 'package:playchess2earn/src/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_report_repository.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';
import 'package:playchess2earn/src/features/chat/domain/usecases/fetch_chat_history_use_case.dart';
import 'package:playchess2earn/src/features/chat/domain/usecases/fetch_older_chat_history_use_case.dart';
import 'package:playchess2earn/src/features/chat/domain/usecases/report_chat_message_use_case.dart';
import 'package:playchess2earn/src/features/chat/domain/usecases/send_chat_message_use_case.dart';
import 'package:playchess2earn/src/features/chat/domain/usecases/watch_chat_messages_use_case.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

final _log = Logger('ChatController');

/// The repository for one room.
///
/// Keyed on the room alone. It used to carry the signed-in user's id as well,
/// which meant the whole graph — STOMP subscription included — was torn down and
/// rebuilt the moment `currentUserProvider` resolved. Only the private inbox
/// needs the id, and it now carries its own.
@riverpod
ChatRepository chatRepository(Ref ref, ChatRoom room) {
  // A public room is read over the plain channel so an anonymous viewer follows
  // it live; the private inbox stays on the authorized one. Posting always goes
  // through the authorized (send-only) channel.
  final subscribeChannel = room.isPublicRead
      ? ref.watch(stompChannelProvider(room.readTopic))
      : ref.watch(authorizedStompChannelProvider(room.readTopic));

  final sendChannel = ref.watch(
    authorizedStompChannelProvider(room.sendDestination, subscribe: false),
  );

  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return ChatRepositoryImpl(
    realtimeDataSource: ChatRealtimeDataSource(
      subscribeChannel: subscribeChannel,
      sendChannel: sendChannel,
    ),
    remoteDataSource: ChatRemoteDataSource(
      // A public room's history is an anonymous read (like /game/{id}), so the
      // plain dio keeps a guest from tripping the token-refresh interceptor. A
      // direct thread is not public, and the plain dio would send no token and
      // get a 401.
      ChatApi(
        ref.read(room.isPublicRead ? dioProvider : authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
      cancelToken: cancelToken,
    ),
    room: room,
  );
}

/// Reporting rides the **authorized** dio.
///
/// Deliberately not folded into [chatRepository], which sits on the plain dio so
/// an anonymous viewer following a public room does not trip the token-refresh
/// interceptor. A report is an authenticated write and needs the token; bolting
/// it onto the read path would give every guest an interceptor they do not need.
@riverpod
ChatReportRepository chatReportRepository(Ref ref) => ChatReportRepositoryImpl(
  api: ChatApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
ReportChatMessageUseCase reportChatMessageUseCase(Ref ref) =>
    ReportChatMessageUseCase(
      repository: ref.watch(chatReportRepositoryProvider),
    );

@riverpod
SendChatMessageUseCase sendChatMessageUseCase(Ref ref, ChatRoom room) =>
    SendChatMessageUseCase(repository: ref.read(chatRepositoryProvider(room)));

@riverpod
FetchChatHistoryUseCase fetchChatHistoryUseCase(Ref ref, ChatRoom room) =>
    FetchChatHistoryUseCase(repository: ref.read(chatRepositoryProvider(room)));

@riverpod
FetchOlderChatHistoryUseCase fetchOlderChatHistoryUseCase(
  Ref ref,
  ChatRoom room,
) => FetchOlderChatHistoryUseCase(
  repository: ref.read(chatRepositoryProvider(room)),
);

@riverpod
WatchChatMessagesUseCase watchChatMessagesUseCase(Ref ref, ChatRoom room) =>
    WatchChatMessagesUseCase(
      repository: ref.read(chatRepositoryProvider(room)),
    );

@riverpod
class ChatController extends _$ChatController {
  /// Prepend one page of older messages.
  ///
  /// Returns false when there was nothing left, so the caller can retire the
  /// affordance instead of offering a button that does nothing. Deliberately
  /// never sets [AsyncLoading]: the timeline is already on screen and blanking
  /// it to fetch what goes above it is the wrong trade.
  Future<bool> loadOlder() async {
    final current = await future;
    final oldest = current
        .map((message) => message.createdAt)
        .whereType<DateTime>()
        .firstOrNull;

    if (oldest == null) return false;

    final older = await ref
        .read(fetchOlderChatHistoryUseCaseProvider(room))
        .call(before: oldest);

    if (older.isEmpty) return false;

    // Deduped by id like the live merge: the cursor is exclusive, but two
    // messages sharing a millisecond would otherwise arrive twice.
    final seenIds = current
        .map((message) => message.id)
        .whereType<String>()
        .toSet();

    state = AsyncData(
      [
        ...older.where(
          (message) => message.id == null || !seenIds.contains(message.id),
        ),
        ...current,
      ].lock,
    );

    return true;
  }

  void send(String text, {String? replyToId}) {
    ref
        .read(sendChatMessageUseCaseProvider(room))
        .call(text, replyToId: replyToId);
  }

  @override
  Stream<IList<ChatMessage>> build(ChatRoom room) async* {
    // Keep the keyed chat repository alive for this controller's lifetime.
    ref.watch(chatRepositoryProvider(room));

    final fetchHistory = ref.read(fetchChatHistoryUseCaseProvider(room));
    final watchMessages = ref.read(watchChatMessagesUseCaseProvider(room));

    // REST snapshot first — the reliable initial load on (re)open. Falls back
    // to empty for anonymous viewers (no auth) or transient errors; live
    // messages still arrive over STOMP below.
    IList<ChatMessage> history;

    try {
      history = await fetchHistory.call();
    } catch (error, stackTrace) {
      _log.warning('Failed to load chat history', error, stackTrace);
      history = const IListConst([]);
    }

    yield history;

    yield* watchMessages.call().asyncMap((newMessages) async {
      final previousMessages = await future;

      // The REST snapshot and the first live frames overlap: the channel is
      // subscribed when this provider is built, and anything the broadcast
      // stream buffers while the REST call is in flight arrives again here.
      // De-duplicate by id, keeping arrival order.
      final seenIds = previousMessages
          .map((message) => message.id)
          .whereType<String>()
          .toSet();

      final merged = [
        ...previousMessages,
        ...newMessages.where(
          (message) => message.id == null || seenIds.add(message.id!),
        ),
      ];

      return merged.lock;
    });
  }
}
