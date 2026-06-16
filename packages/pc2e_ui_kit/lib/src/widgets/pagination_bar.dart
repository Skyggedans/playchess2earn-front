import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/src/widgets/spacers.dart';

class PaginationBar extends StatelessWidget {
  const PaginationBar({
    super.key,
    required this._current,
    required this._total,
    required this._onFirst,
    required this._onPrevious,
    required this._onNext,
    required this._onLast,
  });

  final int _current;
  final int _total;
  final VoidCallback _onFirst;
  final VoidCallback _onPrevious;
  final VoidCallback _onNext;
  final VoidCallback _onLast;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: _current > 0 ? _onFirst : null,
          icon: const Icon(Boxicons.bx_chevrons_left),
        ),
        const Spacer10(),
        IconButton(
          onPressed: _current > 0 ? _onPrevious : null,
          icon: const Icon(Boxicons.bx_chevron_left),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text('${_current + 1} / $_total'),
        ),
        IconButton(
          onPressed: _current < _total - 1 ? _onNext : null,
          icon: const Icon(Boxicons.bx_chevron_right),
        ),
        const Spacer10(),
        IconButton(
          onPressed: _current < _total - 1 ? _onLast : null,
          icon: const Icon(Boxicons.bx_chevrons_right),
        ),
      ],
    );
  }
}
