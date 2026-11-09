import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The uppercase micro-label above a field (mockup `.flb`).
class SettingsFieldLabel extends StatelessWidget {
  const SettingsFieldLabel({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        text.toUpperCase(),
        style: AppText.label.copyWith(fontSize: 11.5, letterSpacing: .6),
      ),
    );
  }
}

/// A settings text input / textarea (mockup `.st-input` / `.st-textarea`):
/// page-dark fill, hairline border, 10px radius.
class SettingsTextField extends StatelessWidget {
  const SettingsTextField({
    super.key,
    required this.controller,
    this.isEnabled = true,
    this.maxLines = 1,
    this.tooltip,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final bool isEnabled;
  final int maxLines;

  /// Shown on hover when the field is disabled (e.g. the locked username).
  final String? tooltip;

  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;

  /// Fires once on commit (the submit action), not per keystroke — for a
  /// field that should save once the value is settled rather than on every
  /// edit.
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final field = TextField(
      controller: controller,
      enabled: isEnabled,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      cursorColor: Palette.yellow,
      style: AppText.body.copyWith(
        color: isEnabled ? Palette.ink : Palette.inkFaint,
      ),
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: Palette.navy1,
        // Override the global theme's gold focus/hover tint (which turns the
        // field beige on focus) with the app's blue surface.
        focusColor: Palette.navy3,
        hoverColor: Palette.navy3,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 13,
          vertical: 11,
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppRadii.brSm,
          borderSide: BorderSide(color: Palette.line),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppRadii.brSm,
          borderSide: BorderSide(color: Palette.lineStrong),
        ),
        disabledBorder: const OutlineInputBorder(
          borderRadius: AppRadii.brSm,
          borderSide: BorderSide(color: Palette.line),
        ),
      ),
    );

    if (tooltip == null) {
      return field;
    }

    return Tooltip(message: tooltip!, child: field);
  }
}

/// A settings dropdown (mockup `.st-select`): input-styled trigger opening a
/// popup menu of `(value, label)` options.
class SettingsSelect<T> extends StatelessWidget {
  const SettingsSelect({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
    this.hintText,
    this.maxMenuHeight,
  });

  /// `(value, label)` pairs, in display order.
  final List<(T, String)> options;

  final T? selected;
  final ValueChanged<T> onSelect;
  final String? hintText;
  final double? maxMenuHeight;

  @override
  Widget build(BuildContext context) {
    final selectedLabel = options
        .where((option) => option.$1 == selected)
        .map((option) => option.$2)
        .firstOrNull;

    return PopupMenuButton<T>(
      tooltip: '',
      position: .under,
      color: Palette.navy3,
      constraints: BoxConstraints(maxHeight: maxMenuHeight ?? 340),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.brSm,
        side: const BorderSide(color: Palette.line),
      ),
      onSelected: onSelect,
      itemBuilder: (context) => options
          .map(
            (option) => PopupMenuItem(
              value: option.$1,
              child: Text(
                option.$2,
                style: AppText.body.copyWith(
                  color: option.$1 == selected ? Palette.yellow : Palette.ink,
                ),
              ),
            ),
          )
          .toList(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        decoration: BoxDecoration(
          color: Palette.navy1,
          borderRadius: AppRadii.brSm,
          border: Border.all(color: Palette.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                selectedLabel ?? hintText ?? '',
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(
                  color: selectedLabel == null ? Palette.inkFaint : Palette.ink,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: Palette.inkDim,
            ),
          ],
        ),
      ),
    );
  }
}
