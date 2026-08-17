import 'package:playchess2earn/src/features/chat/data/api/chat_api.dart';
import 'package:playchess2earn/src/features/chat/data/models/chat.dart';
import 'package:playchess2earn/src/features/chat/domain/repositories/chat_report_repository.dart';

class ChatReportRepositoryImpl implements ChatReportRepository {
  const ChatReportRepositoryImpl({required this._api});

  final ChatApi _api;

  @override
  Future<void> report({required String messageId, String? reason}) =>
      _api.reportMessage(
        report: ChatReportModel(messageId: messageId, reason: reason),
      );
}
