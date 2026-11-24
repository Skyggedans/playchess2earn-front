import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_review_providers.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/presentation/kyc_review_labels.dart';

/// The longest reason or note the server accepts.
const _reasonMaxLength = 500;

/// Asks why [review] is sent back and rejects it. Answers the rejected
/// submission, or null when the reviewer closes the dialog.
Future<KycReview?> showKycRejectDialog(
  BuildContext context, {
  required KycReview review,
}) => showDialog<KycReview>(
  context: context,
  builder: (_) => KycRejectDialog(review: review),
);

/// A reason per photograph and a note. Reject stays off until one of them
/// says something: a rejection that names nothing gets the same photo back.
class KycRejectDialog extends HookConsumerWidget {
  const KycRejectDialog({super.key, required this._review});

  final KycReview _review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kyc.admin;
    final idDocument = useTextEditingController();
    final selfie = useTextEditingController();
    final note = useTextEditingController();
    final isBusy = useState(false);
    final failure = useState<String?>(null);

    useListenable(idDocument);
    useListenable(selfie);
    useListenable(note);

    final rejection = KycRejection(
      idDocumentReason: idDocument.text,
      selfieReason: selfie.text,
      note: note.text,
    );

    Future<void> reject() async {
      isBusy.value = true;
      failure.value = null;

      try {
        final decided = await ref
            .read(rejectKycUseCaseProvider)
            .call(_review.id, rejection);

        if (context.mounted) Navigator.of(context).pop(decided);
      } on Object catch (error) {
        if (!context.mounted) return;

        failure.value = reviewErrorMessage(context, error);
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return AlertDialog(
      title: Text(t.rejectTitle(nickname: _review.nickname)),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            spacing: 14,
            children: [
              Text(t.rejectBody, style: AppText.bodyDim),
              TextField(
                controller: idDocument,
                maxLength: _reasonMaxLength,
                decoration: InputDecoration(labelText: t.idDocumentReason),
              ),
              TextField(
                controller: selfie,
                maxLength: _reasonMaxLength,
                decoration: InputDecoration(labelText: t.selfieReason),
              ),
              TextField(
                key: E2eKeys.adminKycRejectNote,
                controller: note,
                minLines: 2,
                maxLines: 4,
                maxLength: _reasonMaxLength,
                decoration: InputDecoration(labelText: t.note),
              ),
              if (failure.value case final message?)
                Text(
                  message,
                  key: E2eKeys.adminKycFormError,
                  style: AppText.caption.copyWith(color: Palette.red),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: isBusy.value ? null : () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        GoldButton(
          key: E2eKeys.adminKycRejectConfirm,
          isBusy: isBusy.value,
          onPressed: rejection.isEmpty || isBusy.value ? null : reject,
          child: Text(t.reject),
        ),
      ],
    );
  }
}
