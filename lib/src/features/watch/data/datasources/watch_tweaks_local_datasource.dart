import 'dart:convert';

import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_tweaks.dart';
import 'package:playchess2earn/src/features/watch/domain/enums/watch_accent.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The hub's layout preferences, remembered on this device.
///
/// Plain preferences rather than the account's settings: the hub is public, so
/// a guest arranges it too, and a layout choice is not worth a round trip or a
/// row in anyone's profile.
///
/// One JSON blob under one key, decoded defensively — a value written by an
/// older build (or hand-edited) falls back to the default rather than throwing
/// on a page that would otherwise render fine.
class WatchTweaksLocalDataSource {
  const WatchTweaksLocalDataSource();

  static const _key = 'watch_tweaks';

  Future<WatchTweaks> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);

    if (raw == null) return const WatchTweaks();

    try {
      final json = Map<String, dynamic>.from(
        jsonDecode(raw) as Map<String, dynamic>,
      );

      return WatchTweaks(
        density: _decode(LiveCardDensity.values, json['density'], .grid),
        hasFeatured: json['hasFeatured'] as bool? ?? true,
        hasRail: json['hasRail'] as bool? ?? true,
        accent: _decode(WatchAccent.values, json['accent'], .gold),
      );
    } catch (_) {
      return const WatchTweaks();
    }
  }

  Future<void> write(WatchTweaks tweaks) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _key,
      jsonEncode({
        'density': tweaks.density.name,
        'hasFeatured': tweaks.hasFeatured,
        'hasRail': tweaks.hasRail,
        'accent': tweaks.accent.name,
      }),
    );
  }

  T _decode<T extends Enum>(List<T> values, Object? name, T fallback) =>
      values.where((v) => v.name == name).firstOrNull ?? fallback;
}
