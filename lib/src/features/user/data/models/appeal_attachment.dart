import 'package:freezed_annotation/freezed_annotation.dart';

part 'appeal_attachment.freezed.dart';
part 'appeal_attachment.g.dart';

/// One attached file — mirrors the backend `AppealAttachmentDto`.
/// `uploadedAt` is epoch ms. The storage key is never on the wire.
@Freezed(copyWith: false, equal: false)
abstract class AppealAttachmentModel with _$AppealAttachmentModel {
  const factory AppealAttachmentModel({
    required int id,
    String? fileName,
    required String contentType,
    required int sizeBytes,
    int? uploadedAt,
  }) = _AppealAttachmentModel;

  factory AppealAttachmentModel.fromJson(Map<String, dynamic> json) =>
      _$AppealAttachmentModelFromJson(json);
}

/// An appeal's files with their limits — mirrors `AppealAttachmentsDto`.
@Freezed(copyWith: false, equal: false)
abstract class AppealAttachmentsModel with _$AppealAttachmentsModel {
  const factory AppealAttachmentsModel({
    required List<AppealAttachmentModel> attachments,
    required int maxFiles,
    required int maxFileBytes,
    required List<String> acceptedContentTypes,
  }) = _AppealAttachmentsModel;

  factory AppealAttachmentsModel.fromJson(Map<String, dynamic> json) =>
      _$AppealAttachmentsModelFromJson(json);
}
