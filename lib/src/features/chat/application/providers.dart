import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:logging/logging.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/chat/data/api/chat_api.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_realtime_datasource.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_remote_datasource.dart';
import 'package:playchess2earn/src/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';
import 'package:playchess2earn/src/features/chat/domain/usecases/fetch_chat_history_use_case.dart';
import 'package:playchess2earn/src/features/chat/domain/usecases/send_chat_message_use_case.dart';
import 'package:playchess2earn/src/features/chat/domain/usecases/watch_chat_messages_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

final _log = Logger('ChatController');

int? _currentUserId(Ref ref) {
  final authUserAsync = ref.watch(currentUserProvider);

  return authUserAsync.hasValue ? authUserAsync.requireValue?.id : null;
}

@riverpod
ChatRepository chatRepository(
  Ref ref,
  String? gameId,
  int? currentUserId, {
  bool spectators = false,
}) {
  final isGame = gameId != null;

  final readTopic = isGame
      ? (spectators
            ? '/topic/game/$gameId/chat/spectators'
            : '/topic/game/$gameId/chat')
      : '/user/$currentUserId/chat';

  final sendDestination = isGame
      ? (spectators
            ? '/app/game/$gameId/chat/spectators'
            : '/app/game/$gameId/chat')
      : '/user/$currentUserId/chat';

  // A game's chat topic is public, so read it over the plain channel — that
  // lets anonymous spectators follow live messages. The private chat is
  // per-user and stays on the authorized channel. Posting always goes through
  // the authorized (send-only) channel.
  final subscribeChannel = isGame
      ? ref.watch(stompChannelProvider(readTopic))
      : ref.watch(authorizedStompChannelProvider(readTopic));

  final sendChannel = ref.watch(
    authorizedStompChannelProvider(sendDestination, subscribe: false),
  );

  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return ChatRepositoryImpl(
    realtimeDataSource: ChatRealtimeDataSource(
      subscribeChannel: subscribeChannel,
      sendChannel: sendChannel,
    ),
    remoteDataSource: ChatRemoteDataSource(
      // Chat history is a public read (like /game/{id}); use the plain dio so
      // an anonymous viewer doesn't trip the auth token-refresh interceptor.
      ChatApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
      cancelToken: cancelToken,
    ),
    gameId: gameId,
    currentUserId: currentUserId,
    spectators: spectators,
  );
}

@riverpod
SendChatMessageUseCase sendChatMessageUseCase(
  Ref ref,
  String? gameId,
  int? currentUserId, {
  bool spectators = false,
}) => SendChatMessageUseCase(
  repository: ref.read(
    chatRepositoryProvider(gameId, currentUserId, spectators: spectators),
  ),
);

@riverpod
FetchChatHistoryUseCase fetchChatHistoryUseCase(
  Ref ref,
  String? gameId,
  int? currentUserId, {
  bool spectators = false,
}) => FetchChatHistoryUseCase(
  repository: ref.read(
    chatRepositoryProvider(gameId, currentUserId, spectators: spectators),
  ),
);

@riverpod
WatchChatMessagesUseCase watchChatMessagesUseCase(
  Ref ref,
  String? gameId,
  int? currentUserId, {
  bool spectators = false,
}) => WatchChatMessagesUseCase(
  repository: ref.read(
    chatRepositoryProvider(gameId, currentUserId, spectators: spectators),
  ),
);

@riverpod
class ChatController extends _$ChatController {
  void send(String text, {String? replyToId}) {
    ref
        .read(
          sendChatMessageUseCaseProvider(
            gameId,
            _currentUserId(ref),
            spectators: spectators,
          ),
        )
        .call(text, replyToId: replyToId);
  }

  @override
  Stream<IList<ChatMessage>> build(String? gameId, {bool spectators = false}) async* {
    final currentUserId = _currentUserId(ref);

    // Keep the keyed chat repository alive for this controller's lifetime.
    ref.watch(
      chatRepositoryProvider(gameId, currentUserId, spectators: spectators),
    );

    final fetchHistory = ref.read(
      fetchChatHistoryUseCaseProvider(
        gameId,
        currentUserId,
        spectators: spectators,
      ),
    );

    final watchMessages = ref.read(
      watchChatMessagesUseCaseProvider(
        gameId,
        currentUserId,
        spectators: spectators,
      ),
    );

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

      // The server re-broadcasts the full history on every subscribe, so the
      // same message can arrive more than once — de-duplicate by id, keeping
      // arrival order.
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
