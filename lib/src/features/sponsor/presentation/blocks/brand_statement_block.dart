import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/sponsor/application/brand_statement_controller.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// Below this the five columns no longer fit and a row stacks.
const _tableMinWidth = 640.0;

/// Where a brand's money went and came back, line by line.
///
/// Every member sees it, the Analyst included: it is the same read the budget
/// card summarises, and hiding the lines would leave the totals unexplained.
/// Amounts are the signed change to the payer's balance, so the column adds up
/// to what the payer's own ledger shows.
class BrandStatementBlock extends HookConsumerWidget {
  const BrandStatementBlock({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.statement;
    final campaignId = useState<int?>(null);
    final isDownloading = useState(false);
    final campaigns = ref.watch(brandCampaignsProvider(slug)).value ?? const [];
    final provider = brandStatementControllerProvider(slug, campaignId.value);
    final statement = ref.watch(provider);

    return SurfaceCard(
      key: E2eKeys.brandStatement,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: .center,
            children: [
              Text(t.title, style: AppText.h2),
              DropdownButton<int?>(
                key: E2eKeys.brandStatementFilter,
                // Without it the button is as wide as its widest item, and a
                // campaign name of any length overflowed the card on a phone.
                isExpanded: true,
                value: campaignId.value,
                hint: Text(t.allCampaigns),
                items: [
                  DropdownMenuItem<int?>(child: Text(t.allCampaigns)),
                  for (final campaign in campaigns)
                    DropdownMenuItem<int?>(
                      value: campaign.id,
                      child: Text(campaign.name, overflow: .ellipsis),
                    ),
                ],
                onChanged: (value) => campaignId.value = value,
              ),
              GhostButton(
                key: E2eKeys.brandStatementCsv,
                onPressed: isDownloading.value
                    ? null
                    : () async {
                        isDownloading.value = true;

                        try {
                          final isTruncated = await ref
                              .read(provider.notifier)
                              .downloadCsv();

                          // The file is already saved either way; this says
                          // that it is the newest movements and not all of
                          // them, which is not visible from the download.
                          if (isTruncated && context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(t.downloadTruncated)),
                            );
                          }
                        } on Object {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(t.downloadFailed)),
                            );
                          }
                        } finally {
                          isDownloading.value = false;
                        }
                      },
                child: Text(t.downloadCsv),
              ),
            ],
          ),
          const SizedBox(height: 14),
          statement.when(
            loading: () => const PfCardSpinner(),
            error: (_, _) => PfError(
              t.loadFailed,
              retryLabel: t.retry,
              onRetry: () => ref.invalidate(provider),
            ),
            data: (data) => data.rows.isEmpty
                ? EmptyState.line(t.empty)
                : _Rows(rows: data.rows),
          ),
          if (statement.value?.hasMore ?? false) ...[
            const SizedBox(height: 12),
            Align(
              child: GhostButton(
                key: E2eKeys.brandStatementMore,
                onPressed: statement.value!.isLoadingMore
                    ? null
                    : () async {
                        final hasLoaded = await ref
                            .read(provider.notifier)
                            .loadMore();

                        if (!hasLoaded && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(t.loadMoreFailed)),
                          );
                        }
                      },
                child: Text(t.loadMore),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.rows});

  final List<SponsorStatementRow> rows;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.statement;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isTable = constraints.maxWidth >= _tableMinWidth;

        return Column(
          crossAxisAlignment: .stretch,
          children: [
            if (isTable) const _HeaderRow(),
            for (final (index, row) in rows.indexed)
              _StatementRow(index: index, row: row, isTable: isTable),
            if (rows.any((row) => row.isMixed)) ...[
              const SizedBox(height: 10),
              Text(t.mixedNote, style: AppText.captionFaint),
            ],
          ],
        );
      },
    );
  }
}

class _HeaderRow extends StatelessWidget {
  const _HeaderRow();

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.statement;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(flex: 2, child: Text(t.colDate, style: AppText.label)),
          Expanded(flex: 4, child: Text(t.colWhat, style: AppText.label)),
          Expanded(flex: 4, child: Text(t.colWhere, style: AppText.label)),
          Expanded(flex: 3, child: Text(t.colPayer, style: AppText.label)),
          Expanded(
            flex: 2,
            child: Text(t.colAmount, style: AppText.label, textAlign: .end),
          ),
        ],
      ),
    );
  }
}

class _StatementRow extends StatelessWidget {
  const _StatementRow({
    required this.index,
    required this.row,
    required this.isTable,
  });

  final int index;
  final SponsorStatementRow row;
  final bool isTable;

  @override
  Widget build(BuildContext context) {
    // The pattern is deliberate — a ledger date is read, sorted and pasted into
    // a spreadsheet — but the locale was simply left out, so the digits came
    // out in whatever locale happened to be the default.
    final date = DateFormat(
      'yyyy-MM-dd',
      LocaleSettings.currentLocale.languageCode,
    ).format(row.at.toLocal());

    final what = statementKindLabel(context, row.kind);
    final name = row.tournamentName ?? row.campaignName ?? '';

    // A row whose campaign and tournament are both gone has no name to star,
    // and " *" in the Where column reads as a typo rather than as the footnote
    // marker it is.
    final where = switch ((name.isEmpty, row.isMixed)) {
      (true, true) => '*',
      (true, false) => '',
      (false, true) => '$name *',
      (false, false) => name,
    };
    final amount = Text(
      row.amount < 0
          ? formatSponsorMoney(row.amount)
          : '+${formatSponsorMoney(row.amount)}',
      style: AppText.bodyBold.copyWith(
        color: row.amount < 0 ? Palette.red : Palette.green,
      ),
      textAlign: .end,
    );

    return Container(
      key: E2eKeys.brandStatementRow(index),
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: isTable
          ? Row(
              children: [
                Expanded(flex: 2, child: Text(date, style: AppText.caption)),
                Expanded(flex: 4, child: Text(what, style: AppText.body)),
                Expanded(flex: 4, child: Text(where, style: AppText.caption)),
                Expanded(
                  flex: 3,
                  child: Text(row.payer, style: AppText.caption),
                ),
                Expanded(flex: 2, child: amount),
              ],
            )
          : Column(
              crossAxisAlignment: .stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(what, style: AppText.body)),
                    amount,
                  ],
                ),
                const SizedBox(height: 2),
                Text(date, style: AppText.captionFaint),
                if (where.isNotEmpty) Text(where, style: AppText.caption),
                Text(row.payer, style: AppText.captionFaint),
              ],
            ),
    );
  }
}
