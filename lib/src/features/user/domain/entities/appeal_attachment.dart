import 'package:freezed_annotation/freezed_annotation.dart';

part 'appeal_attachment.freezed.dart';

/// One file the appellant attached to their appeal, as the server holds it.
///
/// Name, type and size only: the bytes stay in the private store, and the
/// appellant is never handed a link to them — they have the file already.
@Freezed(fromJson: false, toJson: false)
abstract class AppealAttachment with _$AppealAttachment {
  const factory AppealAttachment({
    required int id,

    /// The name as it was sent, cleaned by the server; null when there was none.
    String? fileName,
    required String contentType,
    required int sizeBytes,
    DateTime? uploadedAt,
  }) = _AppealAttachment;
}

/// An appeal's files, with the limits the server enforces on them.
@Freezed(fromJson: false, toJson: false)
abstract class AppealAttachments with _$AppealAttachments {
  const factory AppealAttachments({
    required List<AppealAttachment> attachments,
    required int maxFiles,
    required int maxFileBytes,
    required List<String> acceptedContentTypes,
  }) = _AppealAttachments;

  const AppealAttachments._();

  /// Whether another file would still be taken.
  bool get hasRoom => attachments.length < maxFiles;
}
