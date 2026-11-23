/// The native half of the support chat bridge, selected by a conditional
/// import (`if (dart.library.js_interop)`) the way `core/diagnostics/page_beacon.dart`
/// is. There is no widget in an app binary yet, so every "Contact support"
/// falls back to the mail.
library;

import 'package:playchess2earn/src/core/support/support_chat.dart';

/// The bridge for this platform.
SupportChatBridge createSupportChatBridge() => const _NoChat();

class _NoChat implements SupportChatBridge {
  const _NoChat();

  @override
  Future<bool> open({String? subject}) async => false;

  @override
  void setBubbleVisible({required bool isVisible}) {}
}
