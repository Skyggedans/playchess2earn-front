import 'package:playchess2earn/src/features/chat/domain/repositories/chat_report_repository.dart';

class ReportChatMessageUseCase {
  const ReportChatMessageUseCase({required this._repository});

  final ChatReportRepository _repository;

  Future<void> call({required String messageId, String? reason}) =>
      _repository.report(messageId: messageId, reason: reason);
}
