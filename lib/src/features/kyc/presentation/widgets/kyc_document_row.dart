import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/wallet/integration/formatting.dart';

/// A photograph's name for the rows: the file's own name, else the kind's.
String kycDocumentName(BuildContext context, KycDocument document) {
  final t = context.t.kyc;

  return document.fileName ??
      (document.kind == .idDocument ? t.idDocument : t.selfie);
}

/// One photograph without an upload control: its name, when it was uploaded
/// and where it stands.
class KycDocumentRow extends StatelessWidget {
  const KycDocumentRow({
    required this.kind,
    required this.document,
    this.isUploadTimeShown = false,
    super.key,
  });

  final KycDocumentKind kind;
  final KycDocument? document;
  final bool isUploadTimeShown;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kyc;
    final doc = document;
    final uploadedAt = doc?.uploadedAt;
    final reason = doc?.rejectionReason;

    return Padding(
      key: E2eKeys.kycDocumentRow(kind.name),
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Icon(
            kind == .idDocument
                ? Icons.badge_outlined
                : Icons.photo_camera_outlined,
            color: Palette.inkDim,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              children: [
                Text(
                  doc == null
                      ? (kind == .idDocument ? t.idDocument : t.selfie)
                      : kycDocumentName(context, doc),
                  style: AppText.bodyStrong,
                ),
                if (isUploadTimeShown && uploadedAt != null)
                  Text(
                    t.uploadedAt(when: walletDate(uploadedAt, withTime: true)),
                    style: AppText.captionFaint,
                  ),
                if (reason != null)
                  Text(
                    reason,
                    style: AppText.caption.copyWith(color: Palette.red),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          KycStatusChip(document: doc),
        ],
      ),
    );
  }
}

/// Where one photograph stands, as a coloured word.
class KycStatusChip extends StatelessWidget {
  const KycStatusChip({required this.document, super.key});

  final KycDocument? document;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kyc;

    final (label, color) = switch (document?.status) {
      null => (t.notUploaded, Palette.inkFaint),
      .uploaded => (t.statusUploaded, Palette.caution),
      .accepted => (t.statusAccepted, Palette.green),
      .rejected => (t.statusRejected, Palette.red),
    };

    return Text(label, style: AppText.captionStrong.copyWith(color: color));
  }
}
