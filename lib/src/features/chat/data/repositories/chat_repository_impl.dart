import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_realtime_datasource.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/enums/chat_message_type.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:sprintf/sprintf.dart';

class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl({
    required ChatRealtimeDataSource realtimeDataSource,
    required this.gameId,
    required this.currentUserId,
  }) : _realtimeDataSource = realtimeDataSource;

  final String? gameId;
  final int? currentUserId;
  final ChatRealtimeDataSource _realtimeDataSource;

  static const _gameDestination = '/app/game/%s/chat';
  static const _privateDestination = '/user/%s/chat';

  @override
  void send(String content) {
    final messageModel = ChatMessageModel.fromEntity(
      ChatMessage(
        type: ChatMessageType.inGame,
        content: content,
        createdAt: DateTime.now(),
      ),
    );
    final recipientId = gameId ?? currentUserId;

    if (recipientId == null) {
      throw StateError(
        'Cannot send a private message without a signed-in user',
      );
    }

    _realtimeDataSource.send(
      destination: sprintf(
        gameId != null ? _gameDestination : _privateDestination,
        [recipientId],
      ),
      message: messageModel,
    );
  }

  @override
  Stream<IList<ChatMessage>> watchMessages() {
    return _realtimeDataSource.watchMessages().map(
      (messages) => messages.map((message) => message.toEntity()).toList().lock,
    );
  }
}
