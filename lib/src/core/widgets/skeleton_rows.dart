import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// A list before its first page has arrived: the shape of a few rows, with
/// nothing in them (EG-733).
///
/// A spinner in an empty box says "something is coming" and then the box
/// changes height under the reader. Rows of the list's own rhythm hold the
/// place, so what arrives lands where the eye already is. Deliberately still —
/// a shimmer would keep the page drawing frames for as long as a slow network
/// took.
///
/// One widget for every list, so they all wait the same way: the host says how
/// many rows, how tall, and whether a row starts with a face.
class SkeletonRows extends StatelessWidget {
  const SkeletonRows({
    super.key,
    this._rowCount = 5,
    this._rowHeight = 60,
    this._hasAvatar = true,
  });

  final int _rowCount;
  final double _rowHeight;
  final bool _hasAvatar;

  /// On each row, for a test to count them.
  static const rowKey = ValueKey<String>('skeleton-row');

  /// On the round bone a row with an avatar starts with.
  static const avatarKey = ValueKey<String>('skeleton-avatar');

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        for (var row = 0; row < _rowCount; row++)
          // Each row a little fainter than the one above, so the list reads as
          // trailing off rather than as exactly this many entries.
          Opacity(
            opacity: (1 - row * 0.14).clamp(0.3, 1),
            child: _SkeletonRow(height: _rowHeight, hasAvatar: _hasAvatar),
          ),
      ],
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow({required this._height, required this._hasAvatar});

  final double _height;
  final bool _hasAvatar;

  @override
  Widget build(BuildContext context) {
    final avatar = (_height * 0.6).clamp(20.0, 36.0);

    return Container(
      key: SkeletonRows.rowKey,
      height: _height,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: Row(
        spacing: 14,
        children: [
          if (_hasAvatar)
            SkeletonBone(
              key: SkeletonRows.avatarKey,
              width: avatar,
              height: avatar,
              isRound: true,
            ),
          const Expanded(
            flex: 3,
            child: Column(
              mainAxisAlignment: .center,
              crossAxisAlignment: .start,
              spacing: 7,
              children: [
                FractionallySizedBox(
                  widthFactor: 0.7,
                  child: SkeletonBone(height: 11),
                ),
                FractionallySizedBox(
                  widthFactor: 0.4,
                  child: SkeletonBone(height: 9),
                ),
              ],
            ),
          ),
          const Expanded(flex: 2, child: SkeletonBone(height: 11)),
          const Expanded(child: SkeletonBone(height: 11)),
        ],
      ),
    );
  }
}

/// One placeholder bar — the bone every skeleton here is built from, so a list,
/// a card and a tile all wait in the same tone and radius.
class SkeletonBone extends StatelessWidget {
  const SkeletonBone({
    super.key,
    this._width,
    required this._height,
    this._isRound = false,
  });

  final double? _width;
  final double _height;
  final bool _isRound;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _width,
      height: _height,
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: BorderRadius.circular(_isRound ? _height / 2 : 6),
      ),
    );
  }
}
