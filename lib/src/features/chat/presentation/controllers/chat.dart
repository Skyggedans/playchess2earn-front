import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_realtime_datasource.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';
import 'package:playchess2earn/src/features/chat/data/repositories/chat_repository_impl.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'chat.g.dart';

@riverpod
ChatRepository chatRepository(Ref ref, String? gameId) {
  final authUserAsync = ref.watch(authControllerProvider);
  final authUser = authUserAsync.hasValue ? authUserAsync.requireValue : null;

  return ChatRepositoryImpl(
    realtimeDataSource: ChatRealtimeDataSource(
      ref.watch(chatChannelProvider(gameId)),
    ),
    gameId: gameId,
    currentUserId: authUser?.id,
  );
}

@riverpod
class ChatController extends _$ChatController {
  ChatRepository get _chatRepo => ref.read(chatRepositoryProvider(gameId));

  void send(String text) {
    _chatRepo.send(text);
  }

  @override
  Stream<IList<ChatMessage>> build(String? gameId) async* {
    final chatRepository = ref.watch(chatRepositoryProvider(gameId));

    // yield List<ChatMessage>.empty().lock;

    yield* chatRepository.watchMessages().asyncMap((newMessages) async {
      final previousMessages = await future;

      return [...previousMessages, ...newMessages].lock;
    });
  }
}
