import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';

/// One page of a thread older than what is already on screen.
///
/// Separate from [FetchChatHistoryUseCase] so the initial load — which every
/// room does, cursor or not — keeps its own call site untouched.
class FetchOlderChatHistoryUseCase {
  const FetchOlderChatHistoryUseCase({required this._repository});

  final ChatRepository _repository;

  Future<IList<ChatMessage>> call({required DateTime before}) =>
      _repository.fetchOlderThan(before);
}
