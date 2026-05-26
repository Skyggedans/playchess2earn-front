import 'package:boxicons/boxicons.dart';
import 'package:dropdown_button2/dropdown_button2.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';

class PopUpMenu<I> extends HookWidget {
  const PopUpMenu({
    super.key,
    required this.items,
    required this.itemBuilder,
    required this.onItemSelected,
    this.customButton,
    this.rememberSelection = false,
    this.value,
    this.dropdownWidth,
    this.dropdownDirection = .textDirection,
  });

  final Widget? customButton;
  final DropdownDirection dropdownDirection;
  final double? dropdownWidth;
  final Widget Function(BuildContext context, I item) itemBuilder;
  final List<I> items;
  final void Function(I? value) onItemSelected;
  final bool rememberSelection;
  final I? value;

  @override
  Widget build(BuildContext context) {
    final selectedValue = useState<I?>(value);

    useEffect(() {
      selectedValue.value = value;

      return null;
    }, [value]);

    return DropdownButtonHideUnderline(
      child: DropdownButton2<I>(
        isExpanded: true,
        valueListenable: selectedValue,
        onChanged: (I? value) {
          if (rememberSelection) {
            selectedValue.value = value;
          }

          onItemSelected(value);
        },
        customButton: customButton,
        items: items
            .map(
              (item) => DropdownItem<I>(
                value: item,
                child: itemBuilder(context, item),
              ),
            )
            .toList(),
        dropdownStyleData: DropdownStyleData(
          direction: dropdownDirection,
          decoration: BoxDecoration(
            color: context.appColors.backgroundSwatch.shade800,
            borderRadius: BorderRadius.circular(4),
          ),
          padding: const EdgeInsets.all(6),
          width: dropdownWidth,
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
