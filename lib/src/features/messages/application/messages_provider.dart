import 'package:collection/collection.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/features/messages/data/api/messages_api.dart';
import 'package:playchess2earn/src/features/messages/data/repositories/messages_repository_impl.dart';
import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';
import 'package:playchess2earn/src/features/messages/domain/repositories/messages_repository.dart';
import 'package:playchess2earn/src/features/messages/domain/usecases/get_conversations_use_case.dart';
import 'package:playchess2earn/src/features/messages/domain/usecases/get_unread_messages_count_use_case.dart';
import 'package:playchess2earn/src/features/messages/domain/usecases/mark_conversation_read_use_case.dart';
import 'package:playchess2earn/src/features/messages/domain/usecases/open_conversation_use_case.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'messages_provider.g.dart';

/// Somebody's inbox is never a public read, so every call here rides the
/// authorized Dio.
@riverpod
MessagesRepository messagesRepository(Ref ref) => MessagesRepositoryImpl(
  api: MessagesApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
);

@riverpod
GetConversationsUseCase getConversationsUseCase(Ref ref) =>
    GetConversationsUseCase(repository: ref.read(messagesRepositoryProvider));

@riverpod
OpenConversationUseCase openConversationUseCase(Ref ref) =>
    OpenConversationUseCase(repository: ref.read(messagesRepositoryProvider));

@riverpod
MarkConversationReadUseCase markConversationReadUseCase(Ref ref) =>
    MarkConversationReadUseCase(
      repository: ref.read(messagesRepositoryProvider),
    );

@riverpod
GetUnreadMessagesCountUseCase getUnreadMessagesCountUseCase(Ref ref) =>
    GetUnreadMessagesCountUseCase(
      repository: ref.read(messagesRepositoryProvider),
    );

/// The inbox, most recently active first.
@riverpod
Future<List<ConversationSummary>> conversations(Ref ref) =>
    ref.read(getConversationsUseCaseProvider).call();

/// The inbox row for one thread — where the thread screen learns who it is
/// with.
///
/// Derived from the inbox rather than fetched: the server has no
/// `GET /messages/conversations/{id}`, and the POST that returns a
/// [Conversation] is keyed on the other player's id, which a thread opened
/// from the bell does not have. Null is a real answer, not a failure: a deep
/// link into a thread past the server's hundred-row inbox window finds nothing
/// here, and the screen says so with a placeholder rather than an error.
@riverpod
Future<ConversationSummary?> conversationSummary(
  Ref ref,
  int conversationId,
) async {
  final conversations = await ref.watch(conversationsProvider.future);

  return conversations.firstWhereOrNull((row) => row.id == conversationId);
}

/// The header badge.
///
/// Zero for an anonymous visitor without asking: there is no signed-out view of
/// somebody's inbox, and the request would only 401.
@riverpod
Future<int> unreadMessagesCount(Ref ref) async {
  final isSignedIn = ref.watch(currentUserProvider).value != null;

  if (!isSignedIn) return 0;

  return ref.read(getUnreadMessagesCountUseCaseProvider).call();
}

/// Opening a thread, and marking one read.
@Riverpod(keepAlive: true)
class MessagesActions extends _$MessagesActions {
  @override
  void build() {}

  /// Finds or opens the thread with [userId].
  ///
  /// Rethrows [MessagesNotAllowedException] — the caller shows the refusal
  /// rather than navigating to a thread that was never opened.
  Future<Conversation> open({required int userId}) async {
    final conversation = await ref
        .read(openConversationUseCaseProvider)
        .call(userId: userId);

    ref.invalidate(conversationsProvider);

    return conversation;
  }

  Future<void> markRead({required int conversationId}) async {
    await ref
        .read(markConversationReadUseCaseProvider)
        .call(conversationId: conversationId);

    ref.invalidate(conversationsProvider);
    ref.invalidate(unreadMessagesCountProvider);
  }
}
