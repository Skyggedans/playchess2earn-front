import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_image_picker_provider.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_provider.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/kyc_image_picker.dart';
import 'package:playchess2earn/src/features/kyc/presentation/widgets/kyc_document_row.dart';
import 'package:playchess2earn/src/features/shared/domain/image_kind.dart';

/// One of the two photographs: pick, upload, and say where it stands.
class KycDocumentTile extends HookConsumerWidget {
  const KycDocumentTile({
    required this.kind,
    required this.document,
    required this.maxBytes,
    required this.isEnabled,
    super.key,
  });

  final KycDocumentKind kind;
  final KycDocument? document;
  final int maxBytes;
  final bool isEnabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kyc;
    final isUploading = useState(false);
    final error = useState<String?>(null);

    Future<void> pick() async {
      error.value = null;

      final picker = ref.read(kycImagePickerProvider);
      final KycPickedImage? file;

      // A picker that cannot open says so on the tile: without this the tap
      // would end in nothing at all.
      try {
        file = await switch (kind) {
          .idDocument => picker.pickDocument(),
          .selfie => picker.takeSelfie(),
        };
      } catch (e) {
        error.value = t.pickFailed(error: _message(e));

        return;
      }

      if (file == null) return;

      final bytes = file.bytes;

      if (bytes.length > maxBytes) {
        error.value = t.tooBig(
          size: _megabytes(bytes.length),
          limit: _megabytes(maxBytes),
        );

        return;
      }

      final contentType = sniffImageContentType(bytes);

      // Named here rather than left to the server: an iPhone shoots HEIC by
      // default, the server cannot decode it, and "that file is not an image"
      // is not something anybody can act on.
      if (contentType == 'image/heic') {
        error.value = t.heic;

        return;
      }

      // Named for the same reason HEIC is: the server has no reader for it,
      // and "that file could not be read as an image" is not something anybody
      // can act on when the file opens fine everywhere else.
      if (contentType == 'image/webp') {
        error.value = t.webp;

        return;
      }

      if (contentType == null) {
        error.value = t.wrongType(type: _extension(file.name));

        return;
      }

      isUploading.value = true;

      try {
        await ref
            .read(kycActionsProvider.notifier)
            .upload(
              kind: kind,
              bytes: bytes,
              filename: file.name,
              contentType: contentType,
            );
      } catch (e) {
        error.value = t.uploadFailed(error: _message(e));
      } finally {
        isUploading.value = false;
      }
    }

    final (label, hint) = switch (kind) {
      .idDocument => (t.idDocument, t.idDocumentHint),
      .selfie => (t.selfie, t.selfieHint),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brMd,
        border: Border.all(
          color: document?.status == .rejected
              ? Palette.redBorder
              : Palette.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: AppText.bodyStrong)),
              KycStatusChip(document: document),
            ],
          ),
          const SizedBox(height: 4),
          Text(hint, style: AppText.captionFaint),
          if (document?.rejectionReason != null) ...[
            const SizedBox(height: 8),
            Text(
              document!.rejectionReason!,
              style: AppText.caption.copyWith(color: Palette.red),
            ),
          ],
          if (error.value != null) ...[
            const SizedBox(height: 8),
            Text(
              error.value!,
              style: AppText.caption.copyWith(color: Palette.red),
            ),
          ],
          const SizedBox(height: 12),
          GhostButton(
            key: E2eKeys.kycUpload(kind.name),
            onPressed: isEnabled && !isUploading.value ? pick : null,
            child: Text(
              isUploading.value
                  ? t.uploading
                  : document == null
                  ? kind == .selfie
                        ? t.takeSelfie
                        : t.upload
                  : document?.status == .rejected
                  ? t.uploadNew
                  : t.replace,
            ),
          ),
        ],
      ),
    );
  }

  String _extension(String name) {
    final dot = name.lastIndexOf('.');

    return dot < 0 ? '?' : name.substring(dot + 1);
  }

  String _megabytes(int bytes) =>
      '${(bytes / 1024 / 1024).toStringAsFixed(1)} MB';

  String _message(Object error) {
    final text = error.toString();

    return text.length > 120 ? '${text.substring(0, 120)}…' : text;
  }
}
