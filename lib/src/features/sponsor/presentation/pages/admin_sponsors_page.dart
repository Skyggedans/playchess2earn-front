import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_admin_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/admin_reject_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';

/// The platform reviewers' queue: brands and quizzes waiting to be read.
///
/// For administrators only, and it says so by not existing for anyone else —
/// a player gets the same not-found page as for any address that is not there.
/// The server refuses every call from a non-admin regardless; this only keeps
/// the page from announcing itself.
class AdminSponsorsPage extends ConsumerWidget {
  const AdminSponsorsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);

    if (user.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (user.value?.isAdmin != true) return const NotFoundPage();

    return const _Queue();
  }
}

class _Queue extends StatelessWidget {
  const _Queue();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          top: 28,
          maxWidth: 900,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Text(context.t.sponsor.admin.title, style: AppText.h2),
              const SizedBox(height: 20),
              const _BrandsSection(),
              const SizedBox(height: 28),
              const _QuizzesSection(),
            ],
          ),
        ),
      ),
    );
  }
}

class _BrandsSection extends ConsumerWidget {
  const _BrandsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.admin;
    final brands = ref.watch(pendingBrandsProvider);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(t.brands.title, style: AppText.h3),
        const SizedBox(height: 12),
        brands.when(
          loading: () => const PfCardSpinner(),
          error: (_, _) => PfError(
            t.brands.loadFailed,
            retryLabel: t.retry,
            onRetry: () => ref.invalidate(pendingBrandsProvider),
          ),
          data: (rows) => rows.isEmpty
              ? EmptyState.line(t.empty, key: E2eKeys.adminSponsorsEmptyBrands)
              : Column(
                  crossAxisAlignment: .stretch,
                  children: [for (final brand in rows) _BrandRow(brand: brand)],
                ),
        ),
      ],
    );
  }
}

class _BrandRow extends HookConsumerWidget {
  const _BrandRow({required this.brand});

  final SponsorPendingBrand brand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.admin;
    final isBusy = useState(false);
    final submittedAt = brand.submittedAt;

    Future<void> act(Future<void> Function() action) async {
      if (isBusy.value) return;

      final messenger = ScaffoldMessenger.maybeOf(context);

      isBusy.value = true;

      try {
        await action();

        ref.invalidate(pendingBrandsProvider);
      } catch (failure) {
        messenger?.showSnackBar(
          SnackBar(content: Text(apiErrorMessageOf(failure) ?? t.actionFailed)),
        );
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    Future<void> reject() async {
      final reason = await showAdminRejectDialog(
        context,
        label: t.brands.reason,
      );

      if (reason == null) return;

      await act(
        () => ref.read(rejectBrandUseCaseProvider)(
          brand.slug,
          reason: reason.isEmpty ? null : reason,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SurfaceCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            BrandLogo(
              name: brand.name,
              logoUrl: brand.logoUrl,
              accent: brand.accent,
              size: 44,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [
                  Text(brand.name, style: AppText.bodyBold),
                  const SizedBox(height: 2),
                  Text(brand.categoryLabel, style: AppText.caption),
                  const SizedBox(height: 2),
                  Wrap(
                    spacing: 12,
                    children: [
                      if (submittedAt != null)
                        Text(
                          t.brands.submitted(
                            date: DateFormat.yMMMd(
                              appDateLocale,
                            ).format(submittedAt),
                          ),
                          style: AppText.captionFaint,
                        ),
                      Text(
                        t.brands.members(n: brand.members),
                        style: AppText.captionFaint,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Wrap(
              spacing: 8,
              children: [
                GoldButton(
                  key: E2eKeys.adminSponsorsBrandVerify(brand.slug),
                  onPressed: isBusy.value
                      ? null
                      : () => act(
                          () =>
                              ref.read(verifyBrandUseCaseProvider)(brand.slug),
                        ),
                  child: Text(t.brands.verify),
                ),
                GhostButton(
                  key: E2eKeys.adminSponsorsBrandReject(brand.slug),
                  onPressed: isBusy.value ? null : reject,
                  child: Text(t.brands.reject),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuizzesSection extends ConsumerWidget {
  const _QuizzesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.admin;
    final quizzes = ref.watch(pendingQuizzesProvider);

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(t.quizzes.title, style: AppText.h3),
        const SizedBox(height: 12),
        quizzes.when(
          loading: () => const PfCardSpinner(),
          error: (_, _) => PfError(
            t.quizzes.loadFailed,
            retryLabel: t.retry,
            onRetry: () => ref.invalidate(pendingQuizzesProvider),
          ),
          data: (rows) => rows.isEmpty
              ? EmptyState.line(t.empty, key: E2eKeys.adminSponsorsEmptyQuizzes)
              : Column(
                  crossAxisAlignment: .stretch,
                  children: [for (final quiz in rows) _QuizRow(quiz: quiz)],
                ),
        ),
      ],
    );
  }
}

class _QuizRow extends HookConsumerWidget {
  const _QuizRow({required this.quiz});

  final SponsorQuiz quiz;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.admin;
    final isBusy = useState(false);
    final brandName = quiz.brandName;

    Future<void> act(Future<void> Function() action) async {
      if (isBusy.value) return;

      final messenger = ScaffoldMessenger.maybeOf(context);

      isBusy.value = true;

      try {
        await action();

        ref.invalidate(pendingQuizzesProvider);
      } catch (failure) {
        messenger?.showSnackBar(
          SnackBar(content: Text(apiErrorMessageOf(failure) ?? t.actionFailed)),
        );
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    Future<void> reject() async {
      final note = await showAdminRejectDialog(context, label: t.quizzes.note);

      if (note == null) return;

      await act(
        () => ref.read(rejectQuizUseCaseProvider)(
          quiz.missionId,
          note: note.isEmpty ? null : note,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SurfaceCard(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            if (brandName != null) Text(brandName, style: AppText.caption),
            Text(quiz.title, style: AppText.bodyBold),
            for (final question in quiz.questions)
              _Question(question: question),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              children: [
                GoldButton(
                  key: E2eKeys.adminSponsorsQuizApprove(quiz.missionId),
                  onPressed: isBusy.value
                      ? null
                      : () => act(
                          () => ref.read(approveQuizUseCaseProvider)(
                            quiz.missionId,
                          ),
                        ),
                  child: Text(t.quizzes.approve),
                ),
                GhostButton(
                  key: E2eKeys.adminSponsorsQuizReject(quiz.missionId),
                  onPressed: isBusy.value ? null : reject,
                  child: Text(t.quizzes.reject),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// One question with its options; the correct one is the only one marked, so a
/// reviewer can check the key against the wording without opening anything.
class _Question extends StatelessWidget {
  const _Question({required this.question});

  final SponsorQuizQuestion question;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(question.prompt, style: AppText.captionStrong),
          const SizedBox(height: 4),
          for (final (index, option) in question.options.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Row(
                children: [
                  Icon(
                    index == question.correctIndex
                        ? Icons.check_circle_rounded
                        : Icons.circle_outlined,
                    size: 16,
                    color: index == question.correctIndex
                        ? Palette.green
                        : Palette.inkDim,
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(option, style: AppText.caption)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
