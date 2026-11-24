import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_review_providers.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/domain/usecases/kyc_review_use_cases.dart';
import 'package:playchess2earn/src/features/kyc/presentation/kyc_review_labels.dart';

/// Asks for what the identity document says and approves [review] with it
/// (EG-844). Answers the submission as the server now has it — held as a
/// suspected duplicate rather than approved when the document already
/// verified another account — or null when the reviewer closes the dialog.
Future<KycReview?> showKycApproveDialog(
  BuildContext context, {
  required KycReview review,
}) => showDialog<KycReview>(
  context: context,
  builder: (_) => KycApproveDialog(review: review),
);

/// The issuing country, the document type and its number. Approve stays off
/// until all three are there; a refusal is said under the fields in the
/// server's own words, and the form stays open to be corrected.
class KycApproveDialog extends HookConsumerWidget {
  const KycApproveDialog({super.key, required this._review});

  final KycReview _review;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kyc.admin;
    final country = useTextEditingController();
    final number = useTextEditingController();
    final type = useState<KycIdDocumentType?>(null);
    final isBusy = useState(false);
    final failure = useState<String?>(null);

    useListenable(country);
    useListenable(number);

    final approval = switch (type.value) {
      final documentType? => KycApproval(
        country: country.text,
        documentType: documentType,
        documentNumber: number.text,
      ),
      null => null,
    };

    final isComplete = approval != null && isKycApprovalComplete(approval);
    final countryName = context.t.common.countries[country.text];

    Future<void> approve(KycApproval approval) async {
      isBusy.value = true;
      failure.value = null;

      try {
        final decided = await ref
            .read(approveKycUseCaseProvider)
            .call(_review.id, approval);

        if (context.mounted) Navigator.of(context).pop(decided);
      } on Object catch (error) {
        if (!context.mounted) return;

        failure.value = reviewErrorMessage(context, error);
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return AlertDialog(
      title: Text(t.approveTitle(nickname: _review.nickname)),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            spacing: 14,
            children: [
              Text(t.approveBody, style: AppText.bodyDim),
              TextField(
                key: E2eKeys.adminKycCountry,
                controller: country,
                autofocus: true,
                textCapitalization: .characters,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[A-Za-z]')),
                  LengthLimitingTextInputFormatter(2),
                  const _UpperCaseFormatter(),
                ],
                decoration: InputDecoration(
                  labelText: t.country,
                  hintText: t.countryHint,
                  helperText: countryName,
                ),
              ),
              Text(t.documentType, style: AppText.fieldLabel),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in KycIdDocumentType.values)
                    AppFilterChip(
                      key: E2eKeys.adminKycDocumentType(wireKeyOf(option)),
                      label: documentTypeLabel(context, option),
                      selected: option == type.value,
                      onTap: () => type.value = option,
                    ),
                ],
              ),
              TextField(
                key: E2eKeys.adminKycDocumentNumber,
                controller: number,
                maxLength: kycDocumentNumberMaxLength,
                decoration: InputDecoration(labelText: t.documentNumber),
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
          key: E2eKeys.adminKycApproveConfirm,
          isBusy: isBusy.value,
          onPressed: isComplete && !isBusy.value
              ? () => approve(approval)
              : null,
          child: Text(t.approve),
        ),
      ],
    );
  }
}

/// Upper-cases what is typed, so the field shows the code it will send.
class _UpperCaseFormatter extends TextInputFormatter {
  const _UpperCaseFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}
