import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The leaderboard footer: a "showing X–Y of N" summary and prev / page / next
/// controls. [pageNumber] is 0-based.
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
  });

  final int pageNumber;
  final int pageSize;
  final int rowCount;
  final int totalElements;
  final int totalPages;
  final VoidCallback onPrev;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final from = totalElements == 0 ? 0 : pageNumber * pageSize + 1;
    final to = pageNumber * pageSize + rowCount;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: Text(
              context.t.players.board.showing(
                from: from,
                to: to,
                total: totalElements,
              ),
              style: AppText.caption,
            ),
          ),
          _PagerButton(
            label: '‹',
            isActive: false,
            onTap: pageNumber == 0 ? null : onPrev,
          ),
          const SizedBox(width: 6),
          _PagerButton(label: '${pageNumber + 1}', isActive: true),
          const SizedBox(width: 6),
          _PagerButton(
            label: '›',
            isActive: false,
            onTap: pageNumber >= totalPages - 1 ? null : onNext,
          ),
        ],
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
