import 'package:dio/dio.dart';
import 'package:playchess2earn/src/features/messages/data/api/messages_api.dart';
import 'package:playchess2earn/src/features/messages/data/mappers/messages_mapper.dart';
import 'package:playchess2earn/src/features/messages/data/models/messages.dart';
import 'package:playchess2earn/src/features/messages/domain/entities/conversation.dart';
import 'package:playchess2earn/src/features/messages/domain/repositories/messages_repository.dart';

class MessagesRepositoryImpl implements MessagesRepository {
  MessagesRepositoryImpl({required this._api});

  final MessagesApi _api;

  @override
  Future<List<ConversationSummary>> getConversations() async {
    final models = await _api.getConversations();

    return models.map(conversationSummaryModelToEntity).toList();
  }

  @override
  Future<Conversation> openConversation({required int userId}) async {
    try {
      final model = await _api.openConversation(
        request: OpenConversationRequestModel(userId: userId),
      );

      return conversationModelToEntity(model);
    } on DioException catch (error) {
      final data = error.response?.data;

      if (data is Map<String, dynamic> && data['error'] == _notAllowedCode) {
        throw const MessagesNotAllowedException();
      }

      rethrow;
    }
  }

  @override
  Future<void> markRead({required int conversationId}) =>
      _api.markRead(conversationId: conversationId);

  @override
  Future<int> getUnreadCount() async {
    final model = await _api.getUnreadCount();

    return model.count;
  }
}

const _notAllowedCode = 'DM_NOT_ALLOWED';
