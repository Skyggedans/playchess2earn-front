import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/chat/data/repositories/chat_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'chat.g.dart';

@riverpod
ChatRepository chatRepository(Ref ref, String? gameId) =>
    ChatRepository(ref, gameId);

@riverpod
class ChatController extends _$ChatController {
  ChatRepository get _chatRepo => ref.read(chatRepositoryProvider(gameId));

  void send(String text) {
    _chatRepo.send(text);
  }

  @override
  Stream<IList<ChatMessage>> build(String? gameId) async* {
    final chatChannel = ref.watch(chatChannelProvider(gameId));

    // yield List<ChatMessage>.empty().lock;

    yield* chatChannel.stream
        .map((data) {
          final messages = List<Map<String, dynamic>>.from(data as List)
              .map((json) {
                final chatMessageModel = ChatMessageModel.fromJson(json);
                final message = chatMessageModel.toEntity();

                return message;
              })
              .toList()
              .lock;

          return messages;
        })
        .asyncMap((newMessages) async {
          final previousMessages = await future;

          return [...previousMessages, ...newMessages].lock;
        });
  }
}
