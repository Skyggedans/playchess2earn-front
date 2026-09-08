import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The leaderboard footer: a "next page" pill, a "showing X–Y of N" summary,
/// and a numbered strip. [pageNumber] is 0-based.
///
/// The design's pager is a cumulative reveal — "Load more" grows the list and a
/// page number jumps to `n × 12` rows from the top. The API pages for real, and
/// reconciling the two would cost the rank numbering (which counts from the
/// page offset), the contract that picking a row clears when the page changes,
/// and any single meaning for "page 7". So this pages, and only the chrome
/// follows the design: a pill on the left instead of "Load more", the same
/// summary in the middle, the design's gold strip on the right.
///
/// The strip windows around the current page rather than showing a fixed
/// `1..5 … last`. With real paging that fixed set leaves a reader on page 7 of
/// 20 able to reach pages 1–5 and 20, and nothing else.
class PlayersPager extends StatelessWidget {
  const PlayersPager({
    super.key,
    required this.pageNumber,
    required this.pageSize,
    required this.rowCount,
    required this.totalElements,
    required this.totalPages,
    required this.onPrev,
    required this.onNext,
    required this.onPage,
  });

  final int pageNumber;
  final int pageSize;
  final int rowCount;
  final int totalElements;
  final int totalPages;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final board = context.t.players.board;
    final from = totalElements == 0 ? 0 : pageNumber * pageSize + 1;
    final to = pageNumber * pageSize + rowCount;
    final isLastPage = pageNumber >= totalPages - 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      child: Wrap(
        alignment: .spaceBetween,
        crossAxisAlignment: .center,
        runSpacing: 12,
        spacing: 12,
        children: [
          _NextPagePill(
            label: board.nextPage,
            onTap: isLastPage ? null : onNext,
          ),
          Text(
            board.showing(from: from, to: to, total: totalElements),
            style: AppText.caption,
          ),
          Row(
            mainAxisSize: .min,
            children: [
              _PagerButton(
                label: '‹',
                isActive: false,
                onTap: pageNumber == 0 ? null : onPrev,
              ),
              const SizedBox(width: 6),
              for (final entry in _strip(pageNumber, totalPages)) ...[
                if (entry == null)
                  const _PagerGap()
                else
                  _PagerButton(
                    label: '${entry + 1}',
                    isActive: entry == pageNumber,
                    onTap: entry == pageNumber ? null : () => onPage(entry),
                  ),
                const SizedBox(width: 6),
              ],
              _PagerButton(
                label: '›',
                isActive: false,
                onTap: isLastPage ? null : onNext,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The page numbers to offer, 0-based, with null standing for an ellipsis.
  ///
  /// Always the first and last page, plus a window around the current one, so
  /// every page stays reachable in at most two clicks however deep you are.
  static List<int?> _strip(int current, int totalPages) {
    if (totalPages <= 7) {
      return List<int?>.generate(totalPages, (index) => index);
    }

    final window = <int>{
      0,
      totalPages - 1,
      ...[
        current - 1,
        current,
        current + 1,
      ].where((page) => page > 0 && page < totalPages - 1),
    }.toList()..sort();

    return window.indexed
        .expand<int?>(
          (entry) => entry.$1 > 0 && entry.$2 - window[entry.$1 - 1] > 1
              ? [null, entry.$2]
              : [entry.$2],
        )
        .toList();
  }
}

/// The design's left-hand pill. Labelled "Next page", not "Load more players":
/// this replaces the list rather than growing it, and the other wording would
/// be a promise the pager does not keep.
class _NextPagePill extends StatelessWidget {
  const _NextPagePill({required this.label, this.onTap});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? .4 : 1,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: Palette.navy2,
            borderRadius: AppRadii.brMd,
            border: Border.all(color: Palette.lineStrong),
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              Text(
                label,
                style: AppText.bodyStrong.copyWith(color: Palette.ink),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: Palette.inkDim,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PagerGap extends StatelessWidget {
  const _PagerGap();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 18,
      height: 34,
      child: Center(
        child: Text(
          '…',
          style: AppText.bodyStrong.copyWith(color: Palette.inkFaint),
        ),
      ),
    );
  }
}

class _PagerButton extends StatelessWidget {
  const _PagerButton({required this.label, required this.isActive, this.onTap});

  final String label;
  final bool isActive;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isEnabled = isActive || onTap != null;

    return GestureDetector(
      onTap: onTap,
      child: Opacity(
        opacity: isEnabled ? 1 : .4,
        child: Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isActive ? Palette.yellowFill16 : Palette.navy3,
            borderRadius: AppRadii.brSm,
            border: Border.all(
              color: isActive ? Palette.lineStrong : Palette.line,
            ),
          ),
          child: Text(
            label,
            style: AppText.bodyStrong.copyWith(
              color: isActive ? Palette.yellow : Palette.inkDim,
            ),
          ),
        ),
      ),
    );
  }
}
