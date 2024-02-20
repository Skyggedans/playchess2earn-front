import 'package:flutter/material.dart';

class MiniSwitch extends StatelessWidget {
  const MiniSwitch({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final ValueChanged<bool>? onChanged;
  final bool value;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 0.7,
      child: Switch(
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
