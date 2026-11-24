import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_review_providers.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc_review.dart';
import 'package:playchess2earn/src/features/kyc/presentation/kyc_review_labels.dart';
import 'package:playchess2earn/src/features/kyc/presentation/widgets/kyc_review_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';

/// The two queues a reviewer works through: submissions waiting for a person,
/// and those held because their document already verified another account.
const List<KycVerificationStatus> _tabs = [.pending, .duplicateSuspected];

/// `/admin/kyc` (EG-844): the identity review queue. Approving asks for what
/// the document says; a document another account was verified with is held as
/// a suspected duplicate, listed on its own tab and only rejected from there.
///
/// For administrators only, and it says so by not existing for anyone else.
/// The server refuses every other caller regardless.
class AdminKycPage extends ConsumerWidget {
  const AdminKycPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    if (user.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (user.value?.isAdmin != true) return const NotFoundPage();

    return const _ReviewPage();
  }
}

class _ReviewPage extends HookWidget {
  const _ReviewPage();

  @override
  Widget build(BuildContext context) {
    final t = context.t.kyc.admin;
    final status = useState(KycVerificationStatus.pending);
    final notice = useState<({String message, bool isHeld})?>(null);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          top: 28,
          maxWidth: 760,
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              Text(t.title, style: AppText.h2),
              Text(t.subtitle, style: AppText.bodyDim),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tab in _tabs)
                    AppFilterChip(
                      key: E2eKeys.adminKycTab(wireKeyOf(tab)),
                      label: tab == .duplicateSuspected
                          ? t.tabDuplicates
                          : t.tabPending,
                      selected: tab == status.value,
                      onTap: () => status.value = tab,
                    ),
                ],
              ),
              if (notice.value case (:final message, :final isHeld)?)
                _Notice(message: message, isHeld: isHeld),
              _Queue(
                status: status.value,
                onDecided: (message, {required isHeld}) =>
                    notice.value = (message: message, isHeld: isHeld),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// How the last decision came out. A held approval is a warning: the player
/// is not verified, and the reviewer has to know why.
class _Notice extends StatelessWidget {
  const _Notice({required this._message, required this._isHeld});

  final String _message;
  final bool _isHeld;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: E2eKeys.adminKycNotice,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: _isHeld ? Palette.cautionFill12 : Palette.navy3,
        borderRadius: AppRadii.brSm,
        border: Border.all(
          color: _isHeld ? Palette.cautionBorder : Palette.line,
        ),
      ),
      child: Text(
        _message,
        style: _isHeld
            ? AppText.bodyBold.copyWith(color: Palette.caution)
            : AppText.body,
      ),
    );
  }
}

class _Queue extends ConsumerWidget {
  const _Queue({required this._status, required this._onDecided});

  final KycVerificationStatus _status;
  final void Function(String message, {required bool isHeld}) _onDecided;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kyc.admin;
    final queue = ref.watch(kycQueueProvider(_status));

    return switch (queue) {
      AsyncValue(:final value?) when value.isEmpty => EmptyState.line(t.empty),
      AsyncValue(:final value?) => Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          for (final review in value)
            KycReviewCard(
              key: ValueKey('admin-kyc-card-${review.id}'),
              review: review,
              onDecided: _onDecided,
            ),
        ],
      ),
      AsyncError() => PfError(
        t.loadFailed,
        onRetry: () => ref.invalidate(kycQueueProvider(_status)),
      ),
      _ => const Center(child: PfSpinner()),
    };
  }
}
