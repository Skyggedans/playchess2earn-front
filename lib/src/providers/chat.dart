import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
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
