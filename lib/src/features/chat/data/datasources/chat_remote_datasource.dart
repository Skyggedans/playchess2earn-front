import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/data/api/chat_api.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';

class ChatRemoteDataSource {
  ChatRemoteDataSource(this._chatApi, {CancelToken? cancelToken})
    : _cancelToken = cancelToken;

  final ChatApi _chatApi;
  final CancelToken? _cancelToken;

  Future<IList<ChatMessageModel>> getHistory({
    required String gameId,
    required bool spectators,
  }) async {
    final messages = spectators
        ? await _chatApi.getSpectatorHistory(
            gameId: gameId,
            cancelToken: _cancelToken,
          )
        : await _chatApi.getGameHistory(
            gameId: gameId,
            cancelToken: _cancelToken,
          );

    return messages.lock;
  }
}
