import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:playchess2earn/src/utils/colors.dart';

const _primaryColor = Color(0xffdf8e2d);
const _backgroundColor = Color(0xff101332);
const _errorColor = Color(0xfff86544);
const _green = Color(0xff37c85b);
const _yellow = Color(0xffd7a76c);

final _primarySwatch = getMaterialColor(_primaryColor);
final _backgroundSwatch = getMaterialColor(_backgroundColor);

final darkTheme = ThemeData(
  fontFamily: GoogleFonts.lato().fontFamily,
  highlightColor: Colors.transparent,
  hoverColor: Colors.transparent,
  splashColor: Colors.transparent,
  splashFactory: NoSplash.splashFactory,
  useMaterial3: true,
  colorScheme: ColorScheme.fromSwatch(
    primarySwatch: _primarySwatch,
    accentColor: _primarySwatch,
    backgroundColor: _backgroundSwatch,
    cardColor: _primarySwatch,
    errorColor: _errorColor,
    brightness: Brightness.dark,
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
    textTheme: ButtonTextTheme.accent,
  ),
  cardTheme: CardTheme(
    // color: _backgroundSwatch.shade600,
    surfaceTintColor: Colors.transparent,
    shadowColor: Colors.transparent,
    elevation: 0,
    margin: const EdgeInsets.all(2),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(4),
    ),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: _primarySwatch.shade200,
    // color: MaterialStatePropertyAll(backgroundSwatch.shade500),
    shape: const StadiumBorder(),
    labelStyle: TextStyle(color: _backgroundSwatch),
  ),
  dataTableTheme: const DataTableThemeData(),
  dialogTheme: DialogTheme(
    shadowColor: Colors.transparent,
    elevation: 10,
    surfaceTintColor: Colors.transparent,
    // backgroundColor: primarySwatch,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(4),
      side: BorderSide(
        color: _primarySwatch,
        width: 2,
      ),
    ),
  ),
  dividerTheme: DividerThemeData(
    color: _backgroundSwatch.shade100,
    thickness: 1,
    space: 1,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ButtonStyle(
      iconSize: const MaterialStatePropertyAll<double>(18),
      shape: MaterialStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      mouseCursor: const MaterialStatePropertyAll(SystemMouseCursors.click),
      foregroundColor: MaterialStatePropertyAll(_backgroundSwatch),
      backgroundColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.hovered)) {
          return _primarySwatch.shade700;
        }

        return _primarySwatch;
      }),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: ButtonStyle(
      iconSize: const MaterialStatePropertyAll<double>(18),
      shape: MaterialStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      mouseCursor: const MaterialStatePropertyAll(SystemMouseCursors.click),
      foregroundColor: MaterialStatePropertyAll(_backgroundSwatch),
      backgroundColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.hovered)) {
          return _primarySwatch.shade900;
        }

        return _primarySwatch.shade700;
      }),
    ),
  ),
  iconButtonTheme: const IconButtonThemeData(
    style: ButtonStyle(
      backgroundColor: MaterialStatePropertyAll(Colors.transparent),
      overlayColor: MaterialStatePropertyAll(Colors.transparent),
      surfaceTintColor: MaterialStatePropertyAll(Colors.transparent),
      foregroundColor: MaterialStatePropertyAll(_primaryColor),
      mouseCursor: MaterialStatePropertyAll(SystemMouseCursors.click),
    ),
  ),
  iconTheme: IconThemeData(
    color: _primarySwatch,
    size: 18,
  ),
  inputDecorationTheme: InputDecorationTheme(
    contentPadding: const EdgeInsets.all(10),
    constraints: const BoxConstraints(
      minHeight: 30,
    ),
    errorBorder: const OutlineInputBorder(
      borderSide: BorderSide(
        color: _errorColor,
        width: 1,
      ),
    ),
    focusedErrorBorder: const OutlineInputBorder(
      borderSide: BorderSide(
        color: _errorColor,
        width: 1,
      ),
    ),
    fillColor: _primarySwatch.shade700,
    filled: true,
    focusColor: _primarySwatch.shade900,
    hintStyle: TextStyle(
      color: _backgroundSwatch.shade500.withAlpha(50),
      fontSize: 14,
      fontWeight: FontWeight.w400,
    ),
    hoverColor: _primarySwatch.shade900,
    isDense: true,
    prefixIconColor: _backgroundColor,
    suffixIconColor: _backgroundColor,
    enabledBorder: const OutlineInputBorder(
      borderSide: BorderSide.none,
    ),
    errorStyle: const TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 0.8,
    ),
    outlineBorder: BorderSide(
      color: _primarySwatch.shade100,
      width: 1,
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: _primarySwatch.shade900,
        width: 1,
      ),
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
  popupMenuTheme: PopupMenuThemeData(
    color: Colors.transparent,
    labelTextStyle:
        MaterialStatePropertyAll(TextStyle(color: _backgroundSwatch)),
    surfaceTintColor: _backgroundSwatch,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    ),
  ),
  segmentedButtonTheme: SegmentedButtonThemeData(
    style: ButtonStyle(
      backgroundColor: MaterialStatePropertyAll(_primarySwatch),
      shape: const MaterialStatePropertyAll(
        StadiumBorder(),
      ),
      side: MaterialStateProperty.resolveWith((Set<MaterialState> states) {
        if (states.contains(MaterialState.disabled)) {
          return const BorderSide(color: Colors.red);
        }
        return null;
      }),
      maximumSize: const MaterialStatePropertyAll(
        Size(10, 10),
      ),
    ),
  ),
  sliderTheme: SliderThemeData(
    inactiveTrackColor: _primarySwatch.shade700,
    secondaryActiveTrackColor: _primarySwatch.shade700,
    overlayColor: Colors.transparent,
    overlayShape: SliderComponentShape.noThumb,
    showValueIndicator: ShowValueIndicator.always,
    thumbColor: _primarySwatch.shade900,
    thumbShape: const RoundSliderThumbShape(
      enabledThumbRadius: 7,
    ),
    trackHeight: 8,
    valueIndicatorColor: Colors.transparent,
    valueIndicatorTextStyle: const TextStyle(
      fontSize: 26,
      fontWeight: FontWeight.w900,
    ),
  ),
  switchTheme: SwitchThemeData(
    thumbColor: MaterialStateProperty.resolveWith((states) {
      if (states.contains(MaterialState.disabled)) {
        return _primarySwatch.shade700;
      } else {
        return _primarySwatch;
      }
    }),
    trackOutlineColor: MaterialStatePropertyAll(_primarySwatch.shade400),
    trackOutlineWidth: const MaterialStatePropertyAll(2),
  ),
  textButtonTheme: TextButtonThemeData(
    style: ButtonStyle(
      iconSize: const MaterialStatePropertyAll(16),
      backgroundColor: const MaterialStatePropertyAll(Colors.transparent),
      overlayColor: const MaterialStatePropertyAll(Colors.transparent),
      mouseCursor: const MaterialStatePropertyAll(SystemMouseCursors.click),
      foregroundColor: MaterialStateProperty.resolveWith((states) {
        if (states.contains(MaterialState.hovered)) {
          return _primarySwatch.shade900;
        }

        return _primarySwatch.shade700;
      }),
    ),
  ),
  textSelectionTheme: TextSelectionThemeData(
    cursorColor: _backgroundSwatch,
    selectionColor: _primarySwatch.shade900,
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
    titleLarge: GoogleFonts.lato(
      fontSize: 22,
      fontWeight: FontWeight.bold,
      color: _primarySwatch.shade700,
    ),
    titleMedium: GoogleFonts.lato(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: _primarySwatch.shade700,
    ),
    titleSmall: GoogleFonts.lato(
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: _primarySwatch.shade700,
    ),
    bodyLarge: GoogleFonts.lato(
      fontSize: 15,
      color: _backgroundSwatch.shade700,
    ),
    bodyMedium: GoogleFonts.lato(
      fontSize: 14,
      color: _primarySwatch.shade700,
    ),
    bodySmall: GoogleFonts.lato(
      fontSize: 13,
      color: _primarySwatch.shade700,
    ),
    labelLarge: GoogleFonts.lato(
      fontSize: 13,
      color: _primarySwatch.shade700,
    ),
    labelMedium: GoogleFonts.lato(
      fontSize: 12,
      color: _primarySwatch.shade700,
    ),
    labelSmall: GoogleFonts.lato(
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
      badge: GoogleFonts.lato(
        color: Colors.white,
        fontSize: 9,
      ),
    ),
  ],
);
