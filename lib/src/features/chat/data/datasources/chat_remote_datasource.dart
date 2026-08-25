import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/data/api/chat_api.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';

class ChatRemoteDataSource {
  ChatRemoteDataSource(this._chatApi, {this._cancelToken});

  final ChatApi _chatApi;
  final CancelToken? _cancelToken;

  /// The room's snapshot, or empty for a room with no REST endpoint behind it.
  ///
  /// [before] asks for the page older than that instant. Only a direct thread
  /// has a cursor behind it; the public rooms are a fixed newest-N snapshot, so
  /// asking them for an older page is answered here rather than by refetching
  /// the same snapshot forever.
  Future<IList<ChatMessageModel>> getHistory(
    ChatRoom room, {
    DateTime? before,
  }) async {
    final messages = switch (room) {
      GameChatRoom() ||
      SpectatorChatRoom() ||
      TournamentChatRoom() when before != null => const <ChatMessageModel>[],
      GameChatRoom(:final gameId) => await _chatApi.getGameHistory(
        gameId: gameId,
        cancelToken: _cancelToken,
      ),
      SpectatorChatRoom(:final gameId) => await _chatApi.getSpectatorHistory(
        gameId: gameId,
        cancelToken: _cancelToken,
      ),
      TournamentChatRoom(:final tournamentId) =>
        await _chatApi.getTournamentHistory(
          tournamentId: tournamentId,
          cancelToken: _cancelToken,
        ),
      DirectChatRoom(:final conversationId) => await _chatApi.getDirectHistory(
        conversationId: conversationId,
        before: before?.millisecondsSinceEpoch,
        cancelToken: _cancelToken,
      ),
    };

    return messages.lock;
  }
}
