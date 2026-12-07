import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/widgets/creator_application_form.dart';

/// The creator program for the PlayInChess Board's Kickstarter campaign
/// (`/kickstarter/creators`, EG-875): what the board is, how the program works,
/// the reward, and the application form.
///
/// [_confirmToken] is the `?confirm=` of the link the application mails; the
/// page confirms it on arrival and says how that went.
class CreatorsProgramPage extends HookConsumerWidget {
  const CreatorsProgramPage({super.key, this._confirmToken});

  final String? _confirmToken;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.creators;
    final confirmation = useState<bool?>(null);
    final formKey = useMemoized(GlobalKey.new);

    useEffect(() {
      final token = _confirmToken;

      if (token == null || token.isEmpty) return null;

      ref
          .read(confirmCreatorApplicationUseCaseProvider)(token)
          .then(
            (_) => confirmation.value = true,
            onError: (Object _) => confirmation.value = false,
          );

      return null;
    }, [_confirmToken]);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          maxWidth: 1080,
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 18,
            children: [
              if (confirmation.value != null)
                _ConfirmationBanner(isConfirmed: confirmation.value!),
              _Hero(
                onApply: () {
                  final target = formKey.currentContext;

                  if (target != null) Scrollable.ensureVisible(target);
                },
              ),
              const _SoonCard(),
              _InfoCard(title: t.productTitle, body: t.productBody),
              Text(t.howTitle, style: AppText.h3),
              AdaptiveColumns(
                minItemWidth: 220,
                maxColumns: 4,
                spacing: 14,
                runSpacing: 14,
                children: [
                  _StepCard(
                    number: 1,
                    title: t.steps.applyTitle,
                    body: t.steps.applyBody,
                  ),
                  _StepCard(
                    number: 2,
                    title: t.steps.linksTitle,
                    body: t.steps.linksBody,
                  ),
                  _StepCard(
                    number: 3,
                    title: t.steps.tellTitle,
                    body: t.steps.tellBody,
                  ),
                  _StepCard(
                    number: 4,
                    title: t.steps.shareTitle,
                    body: t.steps.shareBody,
                  ),
                ],
              ),
              _InfoCard(
                title: t.rewardTitle,
                body: t.rewardBody,
                note: t.rewardNote,
              ),
              CreatorApplicationForm(key: formKey),
              Center(
                child: TextButton(
                  onPressed: () => const CreatorDashboardRoute().go(context),
                  child: Text(t.dashboardLink),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onApply});

  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.creators;

    return Column(
      crossAxisAlignment: .start,
      spacing: 12,
      children: [
        Text(
          t.eyebrow.toUpperCase(),
          style: AppText.caption.copyWith(
            color: Palette.yellow,
            letterSpacing: 1.4,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(t.title, style: AppText.display.copyWith(fontSize: 38)),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Text(t.lede, style: AppText.bodyDim.copyWith(height: 1.6)),
        ),
        GoldButton(onPressed: onApply, child: Text(t.apply)),
      ],
    );
  }
}

class _SoonCard extends StatelessWidget {
  const _SoonCard();

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.creators;

    return SurfaceCard(
      borderColor: Palette.yellow,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 8,
          children: [
            Text(
              t.soonBadge,
              style: AppText.bodyBold.copyWith(color: Palette.yellow),
            ),
            Text(t.soonBody, style: AppText.bodyDim),
          ],
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.title, required this.body, this.note});

  final String title;
  final String body;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 10,
          children: [
            Text(title, style: AppText.h3),
            Text(body, style: AppText.bodyDim.copyWith(height: 1.6)),
            if (note != null)
              Text(
                note!,
                style: AppText.caption.copyWith(color: Palette.inkDim),
              ),
          ],
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.number,
    required this.title,
    required this.body,
  });

  final int number;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 8,
          children: [
            Text(
              '$number',
              style: AppText.display.copyWith(
                fontSize: 28,
                color: Palette.yellow,
              ),
            ),
            Text(title, style: AppText.bodyBold),
            Text(body, style: AppText.bodyDim),
          ],
        ),
      ),
    );
  }
}

class _ConfirmationBanner extends StatelessWidget {
  const _ConfirmationBanner({required this.isConfirmed});

  final bool isConfirmed;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.creators;

    return SurfaceCard(
      borderColor: isConfirmed ? Palette.green : Palette.red,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 6,
          children: [
            if (isConfirmed) Text(t.confirmedTitle, style: AppText.bodyBold),
            Text(
              isConfirmed ? t.confirmedBody : t.confirmFailed,
              style: AppText.bodyDim,
            ),
          ],
        ),
      ),
    );
  }
}
