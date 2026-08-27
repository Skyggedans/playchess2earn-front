import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// One box per digit of the confirmation code.
///
/// Separate boxes rather than one field because the code is read off a screen or
/// out of a piece of paper a digit at a time, and losing your place in a
/// six-character string is the whole reason this shape exists.
///
/// Typing advances, backspace on an empty box steps back, and a pasted code
/// fills the row — the three things people actually do with these.
class WithdrawalCodeField extends HookWidget {
  const WithdrawalCodeField({
    required this.length,
    required this.onCompleted,
    this.isEnabled = true,
    super.key,
  });

  final int length;
  final ValueChanged<String> onCompleted;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final digits = useState(List.filled(length, ''));
    final controllers = List.generate(
      length,
      (_) => useTextEditingController(),
    );
    final nodes = List.generate(length, (_) => useFocusNode());

    void report() {
      final code = digits.value.join();

      if (code.length == length) onCompleted(code);
    }

    void setAt(int index, String value) {
      final typed = value.replaceAll(RegExp(r'\D'), '');

      // A pasted code lands in whichever box had focus; spreading it across the
      // row is the only reading that is ever what somebody meant.
      if (typed.length > 1) {
        final next = [...digits.value];

        for (final (offset, digit) in typed.characters.indexed) {
          final slot = index + offset;

          if (slot >= length) break;

          next[slot] = digit;
          controllers[slot].text = digit;
        }

        digits.value = next;
        nodes[(index + typed.length).clamp(0, length - 1)].requestFocus();
        report();

        return;
      }

      final digit = typed.isEmpty ? '' : typed.characters.last;
      final next = [...digits.value]..[index] = digit;

      digits.value = next;
      controllers[index].text = digit;
      controllers[index].selection = TextSelection.collapsed(
        offset: digit.length,
      );

      if (digit.isNotEmpty && index < length - 1) {
        nodes[index + 1].requestFocus();
      }

      report();
    }

    void onKey(int index, KeyEvent event) {
      if (event is! KeyDownEvent) return;

      if (event.logicalKey != LogicalKeyboardKey.backspace) return;

      if (digits.value[index].isNotEmpty || index == 0) return;

      nodes[index - 1].requestFocus();
    }

    return Row(
      mainAxisAlignment: .center,
      spacing: 8,
      children: [
        for (final index in Iterable<int>.generate(length))
          _CodeBox(
            controller: controllers[index],
            focusNode: nodes[index],
            position: index + 1,
            isEnabled: isEnabled,
            onChanged: (value) => setAt(index, value),
            onKeyEvent: (event) => onKey(index, event),
          ),
      ],
    );
  }
}

class _CodeBox extends StatelessWidget {
  const _CodeBox({
    required this.controller,
    required this.focusNode,
    required this.position,
    required this.isEnabled,
    required this.onChanged,
    required this.onKeyEvent,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int position;
  final bool isEnabled;
  final ValueChanged<String> onChanged;
  final ValueChanged<KeyEvent> onKeyEvent;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 54,
      child: KeyboardListener(
        focusNode: FocusNode(skipTraversal: true, canRequestFocus: false),
        onKeyEvent: onKeyEvent,
        child: TextField(
          controller: controller,
          focusNode: focusNode,
          enabled: isEnabled,
          keyboardType: .number,
          textAlign: .center,
          // Not 1: a paste has to be allowed to land before it is spread across
          // the row, and a hard cap of one character would silently eat it.
          maxLength: null,
          style: AppText.display.copyWith(fontSize: 22),
          decoration: InputDecoration(
            counterText: '',
            contentPadding: EdgeInsets.zero,
            hintText: '',
            label: null,
          ),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
