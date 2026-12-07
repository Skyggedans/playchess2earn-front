import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/kickstarter_format.dart';

/// Creator applications with a status filter and a search, approve and
/// reject, and each creator's posts to verify (EG-875).
class AdminCreatorsTab extends HookConsumerWidget {
  const AdminCreatorsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.admin;
    final status = useState<CreatorStatus?>(.pending);
    final query = useState<String?>(null);

    final creators = ref.watch(
      adminKickstarterCreatorsProvider(
        status: status.value,
        query: query.value,
      ),
    );

    Future<void> download(Future<String> Function() csv, String name) async {
      try {
        final text = await csv();

        await ref.read(fileSaverProvider)(
          filename: name,
          text: text,
          mimeType: 'text/csv',
        );
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      }
    }

    final manage = ref.read(manageKickstarterUseCaseProvider);

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: .center,
          children: [
            for (final value in [
              null,
              ...CreatorStatus.values.where((s) => s != .unknown),
            ])
              AppFilterChip(
                label: switch (value) {
                  null => t.filterAll,
                  .pending => t.creatorStatuses.pending,
                  .approved => t.creatorStatuses.approved,
                  .rejected => t.creatorStatuses.rejected,
                  .unknown => '',
                },
                selected: status.value == value,
                onTap: () => status.value = value,
              ),
            SizedBox(
              width: 260,
              child: TextField(
                decoration: InputDecoration(hintText: t.search, isDense: true),
                onSubmitted: (v) => query.value = v.trim().isEmpty ? null : v,
              ),
            ),
            GhostButton(
              onPressed: () =>
                  download(manage.tagsCsv, 'kickstarter-ref-tags.csv'),
              child: Text(t.exportTags),
            ),
            GhostButton(
              onPressed: () =>
                  download(manage.subscriptionsCsv, 'launch-subscribers.csv'),
              child: Text(t.exportSubscribers),
            ),
          ],
        ),
        switch (creators) {
          AsyncData(:final value) when value.isEmpty => EmptyState.line(
            t.empty,
          ),
          AsyncData(:final value) => Column(
            crossAxisAlignment: .stretch,
            spacing: 10,
            children: [
              for (final creator in value) _CreatorTile(creator: creator),
            ],
          ),
          AsyncError() => PfError(
            t.loadError,
            onRetry: () => ref.invalidate(adminKickstarterCreatorsProvider),
          ),
          _ => const PfSpinner(),
        },
      ],
    );
  }
}

class _CreatorTile extends HookConsumerWidget {
  const _CreatorTile({required this.creator});

  final AdminCreator creator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.admin;
    final isBusy = useState(false);

    Future<void> act(Future<Object?> Function() action) async {
      isBusy.value = true;

      try {
        await action();
        ref
          ..invalidate(adminKickstarterCreatorsProvider)
          ..invalidate(adminKickstarterFunnelProvider);
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    final manage = ref.read(manageKickstarterUseCaseProvider);
    final appliedAt = creator.appliedAt;

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 6,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${creator.nickname} · ${creator.displayName ?? ''}',
                    style: AppText.bodyBold,
                  ),
                ),
                Text(creator.status.name.toUpperCase(), style: AppText.caption),
              ],
            ),
            Text(
              [
                creator.email,
                creator.country ?? '',
                creator.contentLanguage ?? '',
                if (appliedAt != null) t.applied(date: formatDate(appliedAt)),
              ].where((s) => s.isNotEmpty).join(' · '),
              style: AppText.caption,
            ),
            if (!creator.isEmailConfirmed)
              Text(
                t.unconfirmed,
                style: AppText.caption.copyWith(color: Palette.yellow),
              ),
            for (final channel in creator.platforms)
              Text(
                '${platformName(channel.platform)}: ${channel.url}'
                '${channel.audience == null ? '' : ' · ${channel.audience}'}',
                style: AppText.bodyDim,
              ),
            if (creator.comment != null)
              Text(creator.comment!, style: AppText.bodyDim),
            if (creator.tags.isNotEmpty)
              Text(creator.tags.join(', '), style: AppText.caption),
            for (final publication in creator.publications)
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${formatDate(publication.publishedOn)} · ${publication.url}',
                      style: AppText.caption,
                      overflow: .ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: isBusy.value
                        ? null
                        : () => act(
                            () => manage.verifyPublication(
                              publication.id,
                              verified: !publication.verified,
                            ),
                          ),
                    child: Text(publication.verified ? t.unverify : t.verify),
                  ),
                ],
              ),
            Wrap(
              spacing: 8,
              children: [
                if (creator.status != .approved)
                  GoldButton(
                    key: E2eKeys.adminKickstarterApprove,
                    isBusy: isBusy.value,
                    onPressed: isBusy.value || !creator.isEmailConfirmed
                        ? null
                        : () => act(() => manage.approve(creator.id)),
                    child: Text(t.approve),
                  ),
                if (creator.status != .rejected)
                  GhostButton(
                    onPressed: isBusy.value
                        ? null
                        : () => act(() => manage.reject(creator.id)),
                    child: Text(t.reject),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
