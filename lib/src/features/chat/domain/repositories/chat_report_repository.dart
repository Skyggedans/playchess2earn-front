/// Reporting a message to the Tribunal.
///
/// Separate from [ChatRepository] because it is an authenticated write, and the
/// read repository deliberately sits on the plain dio so an anonymous viewer
/// does not trip the token-refresh interceptor while following a public room.
abstract interface class ChatReportRepository {
  Future<void> report({required String messageId, String? reason});
}
