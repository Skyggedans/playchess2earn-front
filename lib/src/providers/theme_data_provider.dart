import 'package:flutter/material.dart';
import 'package:playchess2earn/src/themes/themes.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'theme_data_provider.g.dart';

@riverpod
ThemeData themeData(ThemeDataRef ref) {
  return darkTheme;
}
