import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_review_providers.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/presentation/dialogs/kyc_approve_dialog.dart';
import 'package:playchess2earn/src/features/kyc/presentation/dialogs/kyc_reject_dialog.dart';
import 'package:playchess2earn/src/features/kyc/presentation/kyc_review_labels.dart';
import 'package:url_launcher/url_launcher.dart';

/// One submission in the queue: who sent it, its two photographs to open, and
/// the decisions it can still take. A suspected duplicate names the account
/// it matched and offers only Reject (EG-844).
class KycReviewCard extends HookConsumerWidget {
  const KycReviewCard({
    super.key,
    required this._review,
    required this._onDecided,
  });

  final KycReview _review;

  /// Told the sentence that says how a decision came out, once it has.
  final void Function(String message, {required bool isHeld}) _onDecided;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kyc.admin;
    final failure = useState<String?>(null);
    final localizations = MaterialLocalizations.of(context);
    final submittedAt = _review.submittedAt;

    Future<void> approve() async {
      final decided = await showKycApproveDialog(context, review: _review);

      if (decided == null || !context.mounted) return;

      if (decided.isDuplicateSuspected) {
        _onDecided(
          t.held(id: '${decided.duplicateOfUserId ?? '?'}'),
          isHeld: true,
        );
      } else {
        _onDecided(t.approved(nickname: _review.nickname), isHeld: false);
      }

      ref.invalidate(kycQueueProvider);
    }

    Future<void> reject() async {
      final decided = await showKycRejectDialog(context, review: _review);

      if (decided == null || !context.mounted) return;

      _onDecided(t.rejected(nickname: _review.nickname), isHeld: false);
      ref.invalidate(kycQueueProvider);
    }

    Future<void> open(KycDocumentKind kind) async {
      failure.value = null;

      try {
        final url = await ref
            .read(getKycDocumentUrlUseCaseProvider)
            .call(_review.id, kind);

        await launchUrl(Uri.parse(url), webOnlyWindowName: '_blank');
      } on Object catch (error) {
        if (!context.mounted) return;

        failure.value = reviewErrorMessage(context, error);
      }
    }

    return PfCard(
      key: E2eKeys.adminKycCard(_review.id),
      titleWidget: Row(
        spacing: 10,
        children: [
          Flexible(
            child: Text(
              _review.nickname,
              style: AppText.h3.copyWith(fontSize: 17),
              maxLines: 1,
              overflow: .ellipsis,
            ),
          ),
          Text(t.account(id: '${_review.userId}'), style: AppText.caption),
        ],
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          Text(_review.email, style: AppText.bodyDim),
          if (submittedAt != null)
            Text(
              t.submitted(
                when:
                    '${localizations.formatShortDate(submittedAt)} '
                    '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(submittedAt))}',
              ),
              style: AppText.caption,
            ),
          if (_review.duplicateOfUserId case final matchId?)
            Text(
              t.matches(id: '$matchId'),
              style: AppText.bodyBold.copyWith(color: Palette.caution),
            ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final kind in KycDocumentKind.values)
                _DocumentButton(
                  label: switch (kind) {
                    .idDocument => t.openIdDocument,
                    .selfie => t.openSelfie,
                  },
                  isAvailable: _review.documentOf(kind)?.isAvailable ?? false,
                  onOpen: () => open(kind),
                ),
            ],
          ),
          if (failure.value case final message?)
            Text(message, style: AppText.caption.copyWith(color: Palette.red)),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (_review.canApprove)
                GoldButton(
                  key: E2eKeys.adminKycApprove(_review.id),
                  onPressed: approve,
                  child: Text(t.approve),
                ),
              GhostButton(
                key: E2eKeys.adminKycReject(_review.id),
                onPressed: reject,
                child: Text(t.reject),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Opens one photograph; one the retention sweep has taken says so instead.
class _DocumentButton extends StatelessWidget {
  const _DocumentButton({
    required this._label,
    required this._isAvailable,
    required this._onOpen,
  });

  final String _label;
  final bool _isAvailable;
  final VoidCallback _onOpen;

  @override
  Widget build(BuildContext context) {
    if (!_isAvailable) {
      return Text(
        '$_label · ${context.t.kyc.admin.documentGone}',
        style: AppText.caption,
      );
    }

    return GhostButton(
      onPressed: _onOpen,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Text(_label),
    );
  }
}
