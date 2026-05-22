import 'dart:io';
import 'package:win32_registry/win32_registry.dart';

Future<void> initPlatformSpecifics() async {
  if (Platform.isWindows) {
    await registerAppSchemeWin('pc2e');
  }
}

Future<void> registerAppSchemeWin(String scheme) async {
  String appPath = Platform.resolvedExecutable;

  String protocolRegKey = 'Software\\Classes\\$scheme';
  const RegistryValue protocolRegValue = RegistryValue.string(
    'URL Protocol',
    '',
  );
  String protocolCmdRegKey = 'shell\\open\\command';
  RegistryValue protocolCmdRegValue = RegistryValue.string(
    '',
    '"$appPath" "%1"',
  );

  final regKey = Registry.currentUser.createKey(protocolRegKey);
  regKey.createValue(protocolRegValue);
  regKey.createKey(protocolCmdRegKey).createValue(protocolCmdRegValue);
}

void navigateBack() {}

String? currentWebOrigin() => null;
