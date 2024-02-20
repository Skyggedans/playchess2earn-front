import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/common/common.dart';

class PaginationBar extends StatelessWidget {
  const PaginationBar({
    super.key,
    required this.current,
    required this.total,
    required this.onFirst,
    required this.onPrevious,
    required this.onNext,
    required this.onLast,
  });

  final int current;
  final int total;
  final VoidCallback onFirst;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onLast;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: context.theme.copyWith(
        iconButtonTheme: IconButtonThemeData(
          style: ButtonStyle(
            backgroundColor: const MaterialStatePropertyAll(Colors.transparent),
            iconColor: MaterialStatePropertyAll(context.primaryColor),
            iconSize: const MaterialStatePropertyAll(24),
          ),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: current > 0 ? onFirst : null,
            icon: const Icon(Boxicons.bx_chevrons_left),
          ),
          const Spacer10(),
          IconButton(
            onPressed: current > 0 ? onPrevious : null,
            icon: const Icon(Boxicons.bx_chevron_left),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
            ),
            child: Text('${current + 1} / $total'),
          ),
          IconButton(
            onPressed: current < total - 1 ? onNext : null,
            icon: const Icon(Boxicons.bx_chevron_right),
          ),
          const Spacer10(),
          IconButton(
            onPressed: current < total - 1 ? onLast : null,
            icon: const Icon(Boxicons.bx_chevrons_right),
          ),
        ],
      ),
    );
  }
}
