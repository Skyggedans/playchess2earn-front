import 'package:flutter/material.dart';

class MiniSwitch extends StatelessWidget {
  const MiniSwitch({required this._value, required this._onChanged, super.key});

  final ValueChanged<bool>? _onChanged;
  final bool _value;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 0.7,
      child: Switch(value: _value, onChanged: _onChanged),
    );
  }
}
