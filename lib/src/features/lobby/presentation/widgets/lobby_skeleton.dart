import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The lobby before its first page has arrived: the shape of a few rows, with
/// nothing in them.
///
/// A spinner in an empty box says "something is coming" and then the box
/// changes height under the reader. Rows of the table's own rhythm hold the
/// place, so what arrives lands where the eye already is. Deliberately still —
/// a shimmer would keep the page drawing frames for as long as a slow network
/// took.
class LobbySkeleton extends StatelessWidget {
  const LobbySkeleton({super.key, this._rowCount = 5});

  final int _rowCount;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Column(
        mainAxisSize: .min,
        children: [
          for (var row = 0; row < _rowCount; row++)
            // Each row a little fainter than the one above, so the list reads
            // as trailing off rather than as exactly five games.
            Opacity(opacity: 1 - row * 0.16, child: const _SkeletonRow()),
        ],
      ),
    );
  }
}

class _SkeletonRow extends StatelessWidget {
  const _SkeletonRow();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Palette.line)),
      ),
      child: const Row(
        spacing: 14,
        children: [
          _Bone(width: 36, height: 36, isRound: true),
          Expanded(
            flex: 3,
            child: Column(
              mainAxisAlignment: .center,
              crossAxisAlignment: .start,
              spacing: 7,
              children: [
                FractionallySizedBox(
                  widthFactor: 0.7,
                  child: _Bone(height: 11),
                ),
                FractionallySizedBox(widthFactor: 0.4, child: _Bone(height: 9)),
              ],
            ),
          ),
          Expanded(flex: 2, child: _Bone(height: 11)),
          Expanded(flex: 2, child: _Bone(height: 11)),
          _Bone(width: 72, height: 32),
        ],
      ),
    );
  }
}

/// One placeholder bar.
class _Bone extends StatelessWidget {
  const _Bone({this._width, required this._height, this._isRound = false});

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
