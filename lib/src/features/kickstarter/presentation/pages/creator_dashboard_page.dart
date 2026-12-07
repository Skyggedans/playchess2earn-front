import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/creator_application_validation.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/kickstarter_format.dart';

/// A creator's own dashboard (`/kickstarter/creators/me`, EG-875): their
/// application's status, their links, what the links have done so far, and
/// the posts they add for us to verify. Signed-in only; the account's
/// confirmed email is what ties it to the application.
class CreatorDashboardPage extends ConsumerWidget {
  const CreatorDashboardPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.dashboard;
    final dashboard = ref.watch(creatorDashboardProvider);

    return ColoredBox(
      key: E2eKeys.creatorDashboard,
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          maxWidth: 1080,
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 18,
            children: [
              Text(t.title, style: AppText.h2),
              switch (dashboard) {
                AsyncData(:final value) => _Dashboard(dashboard: value),
                AsyncError(:final error)
                    when error is KickstarterException &&
                        error.statusCode == 404 =>
                  const _NotACreator(),
                AsyncError() => PfError(
                  t.loadError,
                  onRetry: () => ref.invalidate(creatorDashboardProvider),
                ),
                _ => const PfSpinner(),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Dashboard extends StatelessWidget {
  const _Dashboard({required this.dashboard});

  final CreatorDashboard dashboard;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.dashboard;
    final share = dashboard.estimatedShareCents;

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 18,
      children: [
        Text(switch (dashboard.status) {
          .pending => t.status.pending,
          .approved => t.status.approved,
          .rejected => t.status.rejected,
          .unknown => t.status.unknown,
        }, style: AppText.bodyBold),
        if (!dashboard.isEmailConfirmed)
          Text(
            t.confirmEmail,
            style: AppText.bodyDim.copyWith(color: Palette.yellow),
          ),
        if (dashboard.links.isNotEmpty) _Links(links: dashboard.links),
        AdaptiveColumns(
          minItemWidth: 160,
          maxColumns: 5,
          spacing: 12,
          runSpacing: 12,
          children: [
            _Stat(label: t.clicks, value: '${dashboard.clicks}'),
            _Stat(label: t.subscriptions, value: '${dashboard.subscriptions}'),
            _Stat(label: t.pledges, value: '${dashboard.pledges}'),
            _Stat(label: t.pledged, value: formatCents(dashboard.pledgedCents)),
            _Stat(
              label: t.share,
              value: share == null ? t.shareNone : formatCents(share),
            ),
          ],
        ),
        Text(t.shareHint, style: AppText.caption),
        _Publications(publications: dashboard.publications),
        if (dashboard.status != .rejected) const _AddPublication(),
      ],
    );
  }
}

class _Links extends StatelessWidget {
  const _Links({required this.links});

  final List<String> links;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.dashboard;

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            Text(t.links, style: AppText.h3),
            for (final link in links)
              Row(
                children: [
                  Expanded(child: SelectableText(link, style: AppText.body)),
                  TextButton(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: link));

                      if (context.mounted) {
                        AppSnack.of(context).confirm(t.copied);
                      }
                    },
                    child: Text(t.copy),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 6,
          children: [
            Text(label, style: AppText.caption),
            Text(value, style: AppText.h3),
          ],
        ),
      ),
    );
  }
}

class _Publications extends StatelessWidget {
  const _Publications({required this.publications});

  final List<CreatorPublication> publications;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.dashboard;

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 8,
          children: [
            Text(t.publications, style: AppText.h3),
            if (publications.isEmpty)
              Text(t.publicationsEmpty, style: AppText.bodyDim),
            for (final publication in publications)
              Row(
                spacing: 10,
                children: [
                  Expanded(
                    child: Text(
                      publication.url,
                      style: AppText.body,
                      overflow: .ellipsis,
                    ),
                  ),
                  Text(
                    formatDate(publication.publishedOn),
                    style: AppText.caption,
                  ),
                  Text(
                    publication.verified ? t.verified : t.unverified,
                    style: AppText.caption.copyWith(
                      color: publication.verified
                          ? Palette.green
                          : Palette.inkDim,
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _AddPublication extends HookConsumerWidget {
  const _AddPublication();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.dashboard;
    final url = useTextEditingController();
    final date = useTextEditingController();
    final platform = useState(CreatorPlatform.youtube);
    final isBusy = useState(false);
    final failure = useState<String?>(null);

    Future<void> add() async {
      final publishedOn = DateTime.tryParse(date.text.trim());

      if (urlError(url.text) != null || publishedOn == null) {
        failure.value = context.t.kickstarter.creators.errors.url;

        return;
      }

      isBusy.value = true;
      failure.value = null;

      try {
        await ref
            .read(addCreatorPublicationUseCaseProvider)
            .call(
              url: url.text.trim(),
              platform: platform.value,
              publishedOn: publishedOn,
            );

        url.clear();
        date.clear();
        ref.invalidate(creatorDashboardProvider);
      } on KickstarterException catch (e) {
        failure.value = e.message;
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 10,
          children: [
            Text(t.addTitle, style: AppText.h3),
            DropdownButtonFormField<CreatorPlatform>(
              initialValue: platform.value,
              items: [
                for (final value in CreatorPlatform.values.where(
                  (p) => p != .unknown,
                ))
                  DropdownMenuItem(
                    value: value,
                    child: Text(platformName(value)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) platform.value = value;
              },
            ),
            TextField(
              controller: url,
              decoration: InputDecoration(labelText: t.url),
            ),
            TextField(
              controller: date,
              decoration: InputDecoration(labelText: t.date),
            ),
            if (failure.value != null)
              Text(
                failure.value!,
                style: AppText.caption.copyWith(color: Palette.red),
              ),
            Align(
              alignment: .centerLeft,
              child: GoldButton(
                key: E2eKeys.creatorAddPublication,
                isBusy: isBusy.value,
                onPressed: isBusy.value ? null : add,
                child: Text(t.add),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotACreator extends StatelessWidget {
  const _NotACreator();

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.dashboard;

    return Column(
      crossAxisAlignment: .start,
      spacing: 10,
      children: [
        Text(t.notCreator, style: AppText.bodyDim),
        GoldButton(
          onPressed: () => const CreatorsProgramRoute().go(context),
          child: Text(t.applyLink),
        ),
      ],
    );
  }
}
