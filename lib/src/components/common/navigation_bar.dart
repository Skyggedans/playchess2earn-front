import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/components/common/common.dart';

class NavigationBar extends StatelessWidget {
  const NavigationBar({
    super.key,
    required this.onFirst,
    required this.onPrevious,
    required this.onNext,
    required this.onLast,
  });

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
            onPressed: onFirst,
            icon: const Icon(Boxicons.bx_chevrons_left),
          ),
          const Spacer10(),
          IconButton(
            onPressed: onPrevious,
            icon: const Icon(Boxicons.bx_chevron_left),
          ),
          const Spacer10(),
          IconButton(
            onPressed: onNext,
            icon: const Icon(Boxicons.bx_chevron_right),
          ),
          const Spacer10(),
          IconButton(
            onPressed: onLast,
            icon: const Icon(Boxicons.bx_chevrons_right),
          ),
        ],
      ),
    );
  }
}
