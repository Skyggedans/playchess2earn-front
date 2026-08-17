// ignore_for_file: constant_identifier_names, invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

part 'chat.freezed.dart';
part 'chat.g.dart';

ChatMessageModel deserializeChatMessageModel(Map<String, dynamic> json) =>
    ChatMessageModel.fromJson(json);

enum ChatMessageModelType { PRIVATE, IN_GAME, SPECTATOR, SYSTEM, TOURNAMENT }

/// A compact snapshot of the message a reply quotes.
@Freezed(copyWith: false, equal: false)
abstract class ChatQuoteModel with _$ChatQuoteModel {
  const factory ChatQuoteModel({String? who, String? text}) = _ChatQuoteModel;

  factory ChatQuoteModel.fromJson(Map<String, dynamic> json) =>
      _$ChatQuoteModelFromJson(json);
}

/// Inbound broadcast message — mirrors the backend `StompChatMessageDto`
/// (compact keys, sender attached).
@Freezed(copyWith: false, equal: false)
abstract class ChatMessageModel with _$ChatMessageModel {
  const factory ChatMessageModel({
    required String id,
    @JsonKey(name: 't') required ChatMessageModelType type,
    @JsonKey(name: 'ca') required String createdAt,
    @JsonKey(name: 'c') String? content,
    @JsonKey(name: 'fu') StompUserModel? fromUser,
    @JsonKey(name: 'tu') StompUserModel? toUser,
    @JsonKey(name: 'q') ChatQuoteModel? quote,
    @JsonKey(name: 'sc') String? systemCode,
    @JsonKey(name: 'sp')
    @Default(<String, String>{})
    Map<String, String> params,
    @JsonKey(name: 'r') bool? read,
  }) = _ChatMessageModel;

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) =>
      _$ChatMessageModelFromJson(json);
}

/// Outbound payload — the text plus an optional id of the quoted message; the
/// server stamps the id, sender and timestamp and resolves the quote snapshot.
@Freezed(copyWith: false, equal: false)
abstract class SendChatMessageModel with _$SendChatMessageModel {
  const factory SendChatMessageModel({
    required String message,
    String? replyToId,
  }) = _SendChatMessageModel;

  factory SendChatMessageModel.fromJson(Map<String, dynamic> json) =>
      _$SendChatMessageModelFromJson(json);
}

/// A report filed against one message.
@Freezed(copyWith: false, equal: false)
abstract class ChatReportModel with _$ChatReportModel {
  const factory ChatReportModel({
    required String messageId,
    String? reason,
  }) = _ChatReportModel;

  factory ChatReportModel.fromJson(Map<String, dynamic> json) =>
      _$ChatReportModelFromJson(json);
}
