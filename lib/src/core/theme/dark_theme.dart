import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/app_colors_theme.dart';
import 'package:playchess2earn/src/core/theme/app_text_theme.dart';
import 'package:playchess2earn/src/core/theme/page_transitions.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/core/theme/radii.dart';
import 'package:playchess2earn/src/core/theme/text_styles.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';

// Brand palette — yellow (primary) / blue (secondary) over a navy neutral,
// with green / red kept as the only semantic status hues. See `palette.dart`.
const _primaryColor = Palette.yellow;
const _secondaryColor = Palette.blue;
const _backgroundColor = Palette.navy1;
const _errorColor = Palette.red;
const _green = Palette.green;
const _yellow = Palette.yellowSoft;

final _primarySwatch = getMaterialColor(_primaryColor);
final _backgroundSwatch = getMaterialColor(_backgroundColor);

final darkTheme = ThemeData(
  fontFamily: uiFontFamily,
  highlightColor: Colors.transparent,
  hoverColor: Colors.transparent,
  splashColor: Colors.transparent,
  splashFactory: NoSplash.splashFactory,
  useMaterial3: true,
  colorScheme: const ColorScheme(
    brightness: .dark,
    error: _errorColor,
    onError: Palette.onPrimary,
    onPrimary: Palette.onPrimary,
    onSecondary: Palette.ink,
    onSurface: _primaryColor,
    primary: _primaryColor,
    secondary: _secondaryColor,
    surface: _backgroundColor,
  ),
  appBarTheme: AppBarTheme(
    backgroundColor: _backgroundColor,
    foregroundColor: _primarySwatch,
    titleTextStyle: TextStyle(
      color: _primarySwatch.shade500,
      fontFamily: 'Roboto Vidaloka',
      fontSize: 22,
    ),
  ),
  buttonTheme: const ButtonThemeData(
    hoverColor: Colors.transparent,
    textTheme: .accent,
  ),
  cardTheme: CardThemeData(
    // color: _backgroundSwatch.shade600,
    surfaceTintColor: Colors.transparent,
    shadowColor: Colors.transparent,
    elevation: 0,
    margin: const EdgeInsets.all(2),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: _primarySwatch.shade200,
    // color: WidgetStatePropertyAll(backgroundSwatch.shade500),
    shape: const StadiumBorder(),
    labelStyle: TextStyle(color: _backgroundSwatch),
  ),
  dataTableTheme: const DataTableThemeData(),
  // The one dialog surface: a rounded navy card with no outline, matching every
  // dialog that spells the shape out for itself. It used to be a 4px-radius box
  // with a 2px yellow border, which nothing in the app looked like any more —
  // only the dialogs that never set `shape` still showed it, so the old chrome
  // survived by being invisible everywhere it was actually specified.
  dialogTheme: const DialogThemeData(
    shadowColor: Colors.transparent,
    elevation: 10,
    surfaceTintColor: Colors.transparent,
    backgroundColor: Palette.navy2,
    shape: RoundedRectangleBorder(borderRadius: AppRadii.brXl),
  ),
  dividerTheme: DividerThemeData(
    color: _backgroundSwatch.shade100,
    thickness: 1,
    space: 1,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ButtonStyle(
      iconSize: const WidgetStatePropertyAll<double>(18),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
      foregroundColor: WidgetStatePropertyAll(_backgroundSwatch),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered)) {
          return _primarySwatch.shade700;
        }

        return _primarySwatch;
      }),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: ButtonStyle(
      iconSize: const WidgetStatePropertyAll<double>(18),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
      foregroundColor: WidgetStatePropertyAll(_backgroundSwatch),
      backgroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered)) {
          return _primarySwatch.shade900;
        }

        return _primarySwatch.shade700;
      }),
    ),
  ),
  iconButtonTheme: const IconButtonThemeData(
    style: ButtonStyle(
      backgroundColor: WidgetStatePropertyAll(Colors.transparent),
      overlayColor: WidgetStatePropertyAll(Colors.transparent),
      surfaceTintColor: WidgetStatePropertyAll(Colors.transparent),
      foregroundColor: WidgetStatePropertyAll(_primaryColor),
      mouseCursor: WidgetStatePropertyAll(SystemMouseCursors.click),
    ),
  ),
  iconTheme: IconThemeData(color: _primarySwatch, size: 18),
  // Navy-filled inputs. fillColor stays navy in every state — transparent
  // hover/focus overlays avoid the pale-cream flash the yellow primary swatch
  // paints otherwise. Geometry (padding / min-height / border radius) is left at
  // the prior values so compact and custom fields (e.g. the create-game stake
  // input inside an IntrinsicHeight) keep their size.
  inputDecorationTheme: InputDecorationTheme(
    contentPadding: const EdgeInsets.all(10),
    constraints: const BoxConstraints(minHeight: 30),
    filled: true,
    isDense: true,
    fillColor: Palette.navy0.withValues(alpha: .55),
    hoverColor: Colors.transparent,
    focusColor: Colors.transparent,
    hintStyle: const TextStyle(
      color: Palette.inkFaint,
      fontSize: 14,
      fontWeight: FontWeight.w400,
    ),
    prefixIconColor: Palette.inkFaint,
    suffixIconColor: Palette.inkFaint,
    enabledBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: Palette.line),
    ),
    focusedBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: Palette.lineStrong, width: 1.4),
    ),
    errorBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: _errorColor, width: 1),
    ),
    focusedErrorBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: _errorColor, width: 1),
    ),
    errorStyle: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 0.8,
    ),
  ),
  listTileTheme: const ListTileThemeData(
    dense: true,
    iconColor: _backgroundColor,
    selectedColor: _backgroundColor,
    selectedTileColor: _backgroundColor,
    tileColor: _primaryColor,
    textColor: _backgroundColor,
  ),
  pageTransitionsTheme: instantPageTransitions,
  popupMenuTheme: PopupMenuThemeData(
    color: Colors.transparent,
    // The family too: a menu label's default style is this one, not the
    // text theme's, so without it every popup rendered in the platform's
    // font instead of the app's.
    labelTextStyle: WidgetStatePropertyAll(
      TextStyle(fontFamily: uiFontFamily, color: _backgroundSwatch),
    ),
    surfaceTintColor: _backgroundSwatch,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
  ),
  segmentedButtonTheme: SegmentedButtonThemeData(
    style: ButtonStyle(
      backgroundColor: WidgetStatePropertyAll(_primarySwatch),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
      side: WidgetStateProperty.resolveWith((Set<WidgetState> states) {
        if (states.contains(WidgetState.disabled)) {
          return const BorderSide(color: Colors.red);
        }
        return null;
      }),
      maximumSize: const WidgetStatePropertyAll(Size(10, 10)),
    ),
  ),
  sliderTheme: SliderThemeData(
    inactiveTrackColor: _primarySwatch.shade700,
    secondaryActiveTrackColor: _primarySwatch.shade700,
    overlayColor: Colors.transparent,
    overlayShape: SliderComponentShape.noThumb,
    showValueIndicator: .onDrag,
    thumbColor: _primarySwatch.shade900,
    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
    trackHeight: 8,
    valueIndicatorColor: Colors.transparent,
    // The bubble is transparent by design — while dragging, the value reads as
    // a big bare number over the track. That leaves the text with nothing
    // behind it, so it must carry its own colour: without one Material falls
    // back to black, which on the navy background is the same invisible-ink
    // failure `bodyLarge` had. Brand yellow, matching the track it labels.
    valueIndicatorTextStyle: AppText.bodyStrong.copyWith(
      fontSize: 26,
      fontWeight: FontWeight.w900,
      color: _primaryColor,
    ),
  ),
  // `.hp-toast` (design/homepage.css:590-594): a floating navy card with the
  // brand hairline, not Material's black slab. Every confirmation in the app
  // arrives through `showSnackBar`, so the ground is set once here instead of
  // at the thirty-one call sites — and `AppSnack` only adds the glyph tile.
  snackBarTheme: const SnackBarThemeData(
    backgroundColor: Palette.navy3,
    behavior: .floating,
    contentTextStyle: AppText.bodyBold,
    elevation: 10,
    // The mockup floats it 26px off the bottom edge.
    insetPadding: EdgeInsets.fromLTRB(16, 5, 16, 26),
    shape: RoundedRectangleBorder(
      borderRadius: AppRadii.brLg,
      side: BorderSide(color: Palette.lineStrong),
    ),
  ),
  // On is a navy thumb at the end of a gold track, off a gold thumb at the
  // start of an outlined one. A gold thumb on the gold track left the switch
  // a solid pill with no knob, which did not read as a switch (EG-805).
  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith((states) {
      if (states.contains(WidgetState.disabled)) {
        return _primarySwatch.shade700;
      }

      if (states.contains(WidgetState.selected)) return _backgroundColor;

      return _primarySwatch;
    }),
    // Off keeps the default track the owner's report describes as fine.
    trackColor: WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.selected) ? _primaryColor : null,
    ),
    trackOutlineColor: WidgetStatePropertyAll(_primarySwatch.shade400),
    trackOutlineWidth: const WidgetStatePropertyAll(2),
  ),
  textButtonTheme: TextButtonThemeData(
    style: ButtonStyle(
      iconSize: const WidgetStatePropertyAll(16),
      backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      mouseCursor: const WidgetStatePropertyAll(SystemMouseCursors.click),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.hovered)) {
          return _primarySwatch.shade900;
        }

        return _primarySwatch.shade700;
      }),
    ),
  ),
  textSelectionTheme: TextSelectionThemeData(
    cursorColor: Palette.yellow,
    selectionHandleColor: Palette.yellow,
    selectionColor: Palette.yellow.withValues(alpha: .28),
  ),
  textTheme: TextTheme(
    headlineLarge: TextStyle(
      fontFamily: 'Roboto Vidaloka',
      fontSize: 42,
      fontWeight: FontWeight.w100,
      color: _primarySwatch.shade700,
    ),
    headlineMedium: TextStyle(
      fontFamily: 'Roboto Vidaloka',
      fontSize: 38,
      fontWeight: FontWeight.w100,
      color: _primarySwatch.shade700,
    ),
    headlineSmall: TextStyle(
      fontFamily: 'Roboto Vidaloka',
      fontSize: 34,
      fontWeight: FontWeight.w100,
      color: _primarySwatch.shade700,
    ),
    titleLarge: TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 22,
      fontWeight: FontWeight.bold,
      color: _primarySwatch.shade700,
    ),
    titleMedium: TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: _primarySwatch.shade700,
    ),
    titleSmall: TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: _primarySwatch.shade700,
    ),
    // Material resolves a text field's ENTERED text to bodyLarge, so this is
    // the app's input text style whether or not a call site says so. It read
    // from the background swatch — dark ink on the navy fill — which is why
    // every field that did not override `style:` came out unreadable, and why
    // AuthTextField has always had to set one by hand.
    bodyLarge: const TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 15,
      color: Palette.ink,
    ),
    bodyMedium: TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 14,
      color: _primarySwatch.shade700,
    ),
    bodySmall: TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 13,
      color: _primarySwatch.shade700,
    ),
    labelLarge: TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 13,
      color: _primarySwatch.shade700,
    ),
    labelMedium: TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 12,
      color: _primarySwatch.shade700,
    ),
    labelSmall: TextStyle(
      fontFamily: uiFontFamily,
      fontSize: 11,
      color: _primarySwatch.shade700,
    ),
  ),
  toggleButtonsTheme: ToggleButtonsThemeData(
    borderRadius: BorderRadius.circular(40),
    selectedColor: _backgroundSwatch,
    fillColor: Colors.white,
    hoverColor: Colors.white,
  ),
  tooltipTheme: TooltipThemeData(
    decoration: BoxDecoration(
      color: _primarySwatch.shade900,
      borderRadius: BorderRadius.circular(4),
    ),
  ),
  extensions: [
    AppColorsTheme(
      activeToggleColor: Colors.white,
      backgroundSwatch: _backgroundSwatch,
      blackPieceColor: Colors.grey.shade700,
      columnTitleColor: Colors.white,
      okColor: _green,
      evenRowColor: _backgroundSwatch.shade700,
      evenRowVariantColor: _primarySwatch.shade300,
      oddRowColor: _backgroundSwatch.shade600,
      oddRowVariantColor: _primarySwatch,
      primarySwatch: _primarySwatch,
      toggleColor: _primarySwatch.shade900,
      warningColor: _yellow,
      whitePieceColor: Colors.white,
    ),
    AppTextTheme(
      algebraic: const TextStyle(
        fontFamily: 'Chess',
        fontSize: 16,
        color: Colors.white,
      ),
      badge: const TextStyle(
        fontFamily: uiFontFamily,
        fontSize: 9,
        color: Colors.white,
      ),
    ),
    // Supplies the UI-kit's tokens from the app palette — this is the only
    // place the kit and the app meet (the kit itself never imports Palette).
    UiKitTheme(
      primary: Palette.yellow,
      onPrimary: Palette.onPrimary,
      ink: Palette.ink,
      inkDim: Palette.inkDim,
      inkFaint: Palette.inkFaint,
      line: Palette.line,
      lineStrong: Palette.lineStrong,
      surface: Palette.navy2,
      surfaceRaised: Palette.navy3,
      toggleColor: _primarySwatch.shade900,
      menuSurface: _backgroundSwatch.shade800,
      primaryGradient: primaryGradient,
      secondaryGradient: secondaryGradient,
      primaryShadow: primaryShadow,
    ),
  ],
);
