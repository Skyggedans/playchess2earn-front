import 'package:auto_mappr_annotation/auto_mappr_annotation.dart';
import 'package:playchess2earn/src/features/user/data/models/appeal_attachment.dart';
import 'package:playchess2earn/src/features/user/domain/entities/appeal_attachment.dart';

import 'appeal_attachment_mapper.auto_mappr.dart';

@AutoMappr([
  MapType<AppealAttachmentModel, AppealAttachment>(
    fields: [Field('uploadedAt', custom: AppealAttachmentMapper.uploadedAt)],
  ),
  MapType<AppealAttachmentsModel, AppealAttachments>(),
])
class AppealAttachmentMapper extends $AppealAttachmentMapper {
  /// Null stays null: a missing time must not become the epoch.
  static DateTime? uploadedAt(AppealAttachmentModel model) =>
      switch (model.uploadedAt) {
        final millis? => DateTime.fromMillisecondsSinceEpoch(millis),
        null => null,
      };
}

AppealAttachment appealAttachmentModelToEntity(AppealAttachmentModel source) =>
    AppealAttachmentMapper().convert<AppealAttachmentModel, AppealAttachment>(
      source,
    );

AppealAttachments appealAttachmentsModelToEntity(
  AppealAttachmentsModel source,
) => AppealAttachmentMapper()
    .convert<AppealAttachmentsModel, AppealAttachments>(source);
