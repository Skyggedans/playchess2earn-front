import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/auth/presentation/controllers/auth.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'chat.g.dart';

int? _currentUserId(Ref ref) {
  final authUserAsync = ref.watch(authControllerProvider);

  return authUserAsync.hasValue ? authUserAsync.requireValue?.id : null;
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

    // yield List<ChatMessage>.empty().lock;

    yield* chatRepository.watchMessages().asyncMap((newMessages) async {
      final previousMessages = await future;

      return [...previousMessages, ...newMessages].lock;
    });
  }
}
