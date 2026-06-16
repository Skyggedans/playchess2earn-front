import 'package:boxicons/boxicons.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/src/ui_kit_theme.dart';

class PopUpMenu<I> extends HookWidget {
  const PopUpMenu({
    super.key,
    required this._items,
    required this._itemBuilder,
    required this._onItemSelected,
    this._customButton,
    this._rememberSelection = false,
    this._value,
    this._dropdownWidth,
    this._dropdownDirection = .textDirection,
  });

  final Widget? _customButton;
  final DropdownDirection _dropdownDirection;
  final double? _dropdownWidth;
  final Widget Function(BuildContext context, I item) _itemBuilder;
  final List<I> _items;
  final void Function(I? value) _onItemSelected;
  final bool _rememberSelection;
  final I? _value;

  @override
  Widget build(BuildContext context) {
    final selectedValue = useState<I?>(_value);

    useEffect(() {
      selectedValue.value = _value;

      return null;
    }, [_value]);

    return DropdownButtonHideUnderline(
      child: DropdownButton2<I>(
        isExpanded: true,
        valueListenable: selectedValue,
        onChanged: (I? value) {
          if (_rememberSelection) {
            selectedValue.value = value;
          }

          _onItemSelected(value);
        },
        customButton: _customButton,
        items: _items
            .map(
              (item) => DropdownItem<I>(
                value: item,
                child: _itemBuilder(context, item),
              ),
            )
            .toList(),
        dropdownStyleData: DropdownStyleData(
          direction: _dropdownDirection,
          decoration: BoxDecoration(
            color: UiKitTheme.of(context).menuSurface,
            borderRadius: BorderRadius.circular(4),
          ),
          padding: const EdgeInsets.all(6),
          width: _dropdownWidth,
        ),
        iconStyleData: IconStyleData(
          icon: const Icon(Boxicons.bx_chevron_down),
          iconEnabledColor: context.colorSchemePrimary,
        ),
        menuItemStyleData: MenuItemStyleData(
          overlayColor: WidgetStatePropertyAll(context.colorSchemePrimary),
          selectedMenuItemBuilder: (context, child) => DefaultTextStyle(
            style: context.bodyMediumTextStyle!.copyWith(
              color: context.colorSchemePrimary,
            ),
            child: child,
          ),
        ),
        style: context.bodyMediumTextStyle!.copyWith(color: Colors.white),
      ),
    );
  }
}
