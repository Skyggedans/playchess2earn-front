// ignore_for_file: invalid_annotation_target

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:playchess2earn/src/features/shared/data/contracts/user_model.dart';

part 'messages.freezed.dart';
part 'messages.g.dart';

/// Wire model for a thread as the profile's Message button opens it —
/// mirrors `ConversationDto`.
@Freezed(copyWith: false, equal: false)
abstract class ConversationModel with _$ConversationModel {
  const factory ConversationModel({
    required int id,
    StompUserModel? otherUser,
    required String roomKey,
  }) = _ConversationModel;

  factory ConversationModel.fromJson(Map<String, dynamic> json) =>
      _$ConversationModelFromJson(json);
}

/// Wire model for one inbox row — mirrors `ConversationSummaryDto`.
/// `lastMessageAt` is epoch ms and absent on a thread nobody has written in.
@Freezed(copyWith: false, equal: false)
abstract class ConversationSummaryModel with _$ConversationSummaryModel {
  const factory ConversationSummaryModel({
    required int id,
    StompUserModel? otherUser,
    int? lastMessageAt,
    String? lastMessagePreview,
    required int unreadCount,
  }) = _ConversationSummaryModel;

  factory ConversationSummaryModel.fromJson(Map<String, dynamic> json) =>
      _$ConversationSummaryModelFromJson(json);
}

/// Request body for opening (or finding) the thread with one player.
@Freezed(copyWith: false, equal: false, fromJson: false, toJson: true)
abstract class OpenConversationRequestModel
    with _$OpenConversationRequestModel {
  const factory OpenConversationRequestModel({required int userId}) =
      _OpenConversationRequestModel;
}

/// Wire model for the header badge.
@Freezed(copyWith: false, equal: false)
abstract class UnreadMessagesModel with _$UnreadMessagesModel {
  const factory UnreadMessagesModel({required int count}) =
      _UnreadMessagesModel;

  factory UnreadMessagesModel.fromJson(Map<String, dynamic> json) =>
      _$UnreadMessagesModelFromJson(json);
}
