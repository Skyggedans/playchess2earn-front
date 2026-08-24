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
  Future<IList<ChatMessageModel>> getHistory(ChatRoom room) async {
    final messages = switch (room) {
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
        cancelToken: _cancelToken,
      ),
    };

    return messages.lock;
  }
}
