import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/chat/data/chat_room_transport.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_realtime_datasource.dart';
import 'package:playchess2earn/src/features/chat/data/datasources/chat_remote_datasource.dart';
import 'package:playchess2earn/src/features/chat/data/mappers/chat_mapper.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_room.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_repository.dart';

class ChatRepositoryImpl implements ChatRepository {
  ChatRepositoryImpl({
    required this._realtimeDataSource,
    required this._remoteDataSource,
    required this._room,
  });

  final ChatRoom _room;
  final ChatRealtimeDataSource _realtimeDataSource;
  final ChatRemoteDataSource _remoteDataSource;

  @override
  void send(String content, {String? replyToId}) {
    _realtimeDataSource.send(
      destination: _room.sendDestination,
      message: SendChatMessageModel(message: content, replyToId: replyToId),
    );
  }

  @override
  Future<IList<ChatMessage>> fetchHistory() async {
    final messages = await _remoteDataSource.getHistory(_room);

    return messages.map(chatMessageModelToChatMessage).toList().lock;
  }

  @override
  Future<IList<ChatMessage>> fetchOlderThan(DateTime before) async {
    final messages = await _remoteDataSource.getHistory(_room, before: before);

    return messages.map(chatMessageModelToChatMessage).toList().lock;
  }

  @override
  Stream<IList<ChatMessage>> watchMessages() {
    return _realtimeDataSource.watchMessages().map(
      (messages) => messages.map(chatMessageModelToChatMessage).toList().lock,
    );
  }
}
