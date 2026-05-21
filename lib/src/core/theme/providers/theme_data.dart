import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'theme_data.g.dart';

@riverpod
ThemeData themeData(Ref ref) => darkTheme;
