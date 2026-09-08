import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// The one search input in the app: a magnifier, a hint, and a clear button
/// that only exists once there is something to clear.
///
/// Everything about how it looks — fill, borders, hint style, icon colours,
/// the shared input height, the caret — comes from the global theme, so this
/// widget sets none of it. [value] is the search the host currently holds; the
/// field resyncs to it when it changes from elsewhere (a filter reset, a route
/// change) without disturbing what is being typed.
///
/// [onChanged] is optional, for a host that filters as you type — debounce it
/// there, not here: how long to wait is a property of what the search costs, and
/// this widget does not know.
class SearchField extends HookWidget {
  const SearchField({
    super.key,
    required this._hintText,
    required this._onSubmitted,
    this._onChanged,
    this._value = '',
  });

  final String _hintText;
  final ValueChanged<String> _onSubmitted;
  final ValueChanged<String>? _onChanged;
  final String _value;

  @override
  Widget build(BuildContext context) {
    final controller = useTextEditingController(text: _value);

    // The clear button appears and disappears with the text, so the field has
    // to rebuild on every keystroke.
    useValueListenable(controller);

    useEffect(() {
      if (_value != controller.text) {
        controller.text = _value;
      }

      return null;
    }, [_value]);

    void submit(String value) => _onSubmitted(value.trim());

    return TextField(
      controller: controller,
      textInputAction: .search,
      onChanged: _onChanged,
      onSubmitted: submit,
      decoration: InputDecoration(
        hintText: _hintText,
        prefixIcon: const Icon(Icons.search, size: 18),
        suffixIcon: controller.text.isEmpty
            ? null
            : IconButton(
                icon: const Icon(Icons.close, size: 16),
                // Without shrinkWrap the button claims a 48px tap target and
                // inflates the field past the shared input height.
                style: const ButtonStyle(tapTargetSize: .shrinkWrap),
                onPressed: () {
                  controller.clear();
                  submit('');
                },
              ),
      ),
    );
  }
}
