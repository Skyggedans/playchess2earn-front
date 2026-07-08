import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';

/// A short, human-friendly label for this device/browser (e.g. "Pixel 8",
/// "Chrome · Web", "MacBook Pro"), sent as `X-Device-Name` at login so the user
/// can recognise the session in Settings → Active sessions. Best-effort: returns
/// null if the platform info is unavailable — the server then falls back to the
/// User-Agent.
Future<String?> resolveDeviceLabel() async {
  final plugin = DeviceInfoPlugin();

  try {
    if (kIsWeb) {
      final web = await plugin.webBrowserInfo;

      return '${_capitalize(web.browserName.name)} · Web';
    }

    return switch (defaultTargetPlatform) {
      .android => (await plugin.androidInfo).model,
      .iOS => (await plugin.iosInfo).name,
      .macOS => (await plugin.macOsInfo).computerName,
      .windows => (await plugin.windowsInfo).computerName,
      .linux => (await plugin.linuxInfo).prettyName,
      _ => null,
    };
  } catch (_) {
    return null;
  }
}

String _capitalize(String value) =>
    value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);
