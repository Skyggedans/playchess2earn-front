import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_realtime_datasource.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_remote_datasource.dart';
import 'package:playchess2earn/src/features/chat/data/mappers/chat_mapper.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';
import 'package:sprintf/sprintf.dart';

class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl({
    required this._realtimeDataSource,
    required this._remoteDataSource,
    required this._gameId,
    required this._currentUserId,
    this._spectators = false,
  });

  final String? _gameId;
  final int? _currentUserId;
  final bool _spectators;
  final ChatRealtimeDataSource _realtimeDataSource;
  final ChatRemoteDataSource _remoteDataSource;

  static const _gameDestination = '/app/game/%s/chat';
  static const _spectatorDestination = '/app/game/%s/chat/spectators';
  static const _privateDestination = '/user/%s/chat';

  @override
  void send(String content, {String? replyToId}) {
    final recipientId = _gameId ?? _currentUserId;

    if (recipientId == null) {
      throw StateError(
        'Cannot send a private message without a signed-in user',
      );
    }

    final template = _gameId != null
        ? (_spectators ? _spectatorDestination : _gameDestination)
        : _privateDestination;

    _realtimeDataSource.send(
      destination: sprintf(template, [recipientId]),
      message: SendChatMessageModel(message: content, replyToId: replyToId),
    );
  }

  @override
  Future<IList<ChatMessage>> fetchHistory() async {
    final id = _gameId;

    if (id == null) return const IListConst([]);

    final messages = await _remoteDataSource.getHistory(
      gameId: id,
      spectators: _spectators,
    );

    return messages.map(chatMessageModelToChatMessage).toList().lock;
  }

  @override
  Stream<IList<ChatMessage>> watchMessages() {
    return _realtimeDataSource.watchMessages().map(
      (messages) => messages.map(chatMessageModelToChatMessage).toList().lock,
    );
  }
}
