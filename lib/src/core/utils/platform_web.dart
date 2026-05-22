import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:web/web.dart' as web;

Future<void> initPlatformSpecifics() async {
  usePathUrlStrategy();
}

void navigateBack() {
  web.window.history.back();
}

String? currentWebOrigin() => web.window.location.origin;
