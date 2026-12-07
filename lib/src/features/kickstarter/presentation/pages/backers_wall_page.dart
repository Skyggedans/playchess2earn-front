import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/integration/navigation.dart';

/// The public backers wall (`/kickstarter/backers`, EG-877): backers who chose
/// to appear, by tier then date, with a name search and paging. The count at
/// the top is Kickstarter's own figure from the campaign settings, not the
/// number of names here — most backers never link an account.
class BackersWallPage extends HookConsumerWidget {
  const BackersWallPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.backers;
    final page = useState(0);
    final query = useState<String?>(null);
    final wall = ref.watch(
      backersWallProvider(page: page.value, query: query.value),
    );
    final backersCount = ref
        .watch(kickstarterCampaignProvider)
        .value
        ?.backersCount;

    return ColoredBox(
      key: E2eKeys.kickstarterBackersWall,
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          maxWidth: 1080,
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              Text(t.title, style: AppText.h2),
              Text(t.lede, style: AppText.bodyDim),
              if (backersCount != null && backersCount > 0)
                Text(t.count(n: backersCount), style: AppText.h3),
              SizedBox(
                width: 320,
                child: TextField(
                  decoration: InputDecoration(
                    hintText: t.search,
                    isDense: true,
                  ),
                  onSubmitted: (v) {
                    page.value = 0;
                    query.value = v.trim().isEmpty ? null : v.trim();
                  },
                ),
              ),
              switch (wall) {
                AsyncData(:final value) => BackersWallList(
                  wall: value,
                  onPage: (next) => page.value = next,
                ),
                AsyncError() => PfError(
                  t.loadError,
                  onRetry: () => ref.invalidate(backersWallProvider),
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

/// The names on one page of the wall, or the empty state.
class BackersWallList extends StatelessWidget {
  const BackersWallList({
    super.key,
    required this.wall,
    this.onPage,
    this.limit,
  });

  final BackerWall wall;
  final ValueChanged<int>? onPage;

  /// At most this many names, as in the landing's section.
  final int? limit;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.backers;

    if (wall.entries.isEmpty) {
      return Text(
        t.empty,
        key: E2eKeys.kickstarterBackersEmpty,
        style: AppText.bodyDim,
      );
    }

    final shown = limit == null
        ? wall.entries
        : wall.entries.take(limit!).toList();
    final hasMore = (wall.page + 1) * wall.pageSize < wall.total;

    return Column(
      crossAxisAlignment: .stretch,
      spacing: 12,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [for (final entry in shown) _WallName(entry: entry)],
        ),
        if (onPage != null && (hasMore || wall.page > 0))
          Row(
            spacing: 8,
            children: [
              if (wall.page > 0)
                GhostButton(
                  onPressed: () => onPage!(wall.page - 1),
                  child: const Icon(Icons.chevron_left, size: 18),
                ),
              if (hasMore)
                GhostButton(
                  onPressed: () => onPage!(wall.page + 1),
                  child: Text(t.more),
                ),
            ],
          ),
      ],
    );
  }
}

class _WallName extends StatelessWidget {
  const _WallName({required this.entry});

  final BackerWallEntry entry;

  @override
  Widget build(BuildContext context) {
    final nickname = entry.profileNickname;

    final chip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.line),
        borderRadius: AppRadii.brSm,
      ),
      child: Row(
        mainAxisSize: .min,
        spacing: 8,
        children: [
          BackerBadge(label: entry.badgeLabel, icon: entry.badgeIcon),
          Text(entry.name, style: AppText.body),
        ],
      ),
    );

    if (nickname == null) return chip;

    return GestureDetector(
      behavior: .opaque,
      onTap: () => openUserProfile(context, nickname),
      child: MouseRegion(cursor: SystemMouseCursors.click, child: chip),
    );
  }
}
