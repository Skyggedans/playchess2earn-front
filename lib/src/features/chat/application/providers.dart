import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_realtime_datasource.dart';
import 'package:playchess2earn/src/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

int? _currentUserId(Ref ref) {
  final authUserAsync = ref.watch(currentUserProvider);

  return authUserAsync.hasValue ? authUserAsync.requireValue?.id : null;
}

@riverpod
ChatRepository chatRepository(Ref ref, String? gameId, int? currentUserId) {
  return ChatRepositoryImpl(
    realtimeDataSource: ChatRealtimeDataSource(
      ref.watch(
        authorizedStompChannelProvider(
          gameId != null
              ? '/topic/game/$gameId/chat'
              : '/user/$currentUserId/chat',
        ),
      ),
    ),
    gameId: gameId,
    currentUserId: currentUserId,
  );
}

@riverpod
class ChatController extends _$ChatController {
  ChatRepository get _chatRepo =>
      ref.read(chatRepositoryProvider(gameId, _currentUserId(ref)));

  void send(String text) {
    _chatRepo.send(text);
  }

  @override
  Stream<IList<ChatMessage>> build(String? gameId) async* {
    final chatRepository = ref.watch(
      chatRepositoryProvider(gameId, _currentUserId(ref)),
    );

    yield* chatRepository.watchMessages().asyncMap((newMessages) async {
      final previousMessages = await future;

      return [...previousMessages, ...newMessages].lock;
    });
  }
}
