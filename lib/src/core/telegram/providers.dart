import 'package:playchess2earn/src/core/telegram/telegram_bridge.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/telegram/telegram_bridge_web.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// The signed `initData` this launch of the Telegram Mini App carries, or null
/// when the app was not opened inside Telegram (EG-849).
///
/// A provider rather than a direct call, so a test can stand in for Telegram.
/// `keepAlive`: a launch does not change while the app runs.
@Riverpod(keepAlive: true)
String? telegramInitData(Ref ref) => readTelegramInitData();

/// Whether the app runs inside the Telegram Mini App — free play only there:
/// Telegram sells digital goods for Stars alone, so no page that moves money is
/// reachable, and the server refuses a Telegram account's stakes and deposits.
@Riverpod(keepAlive: true)
bool isTelegramMiniApp(Ref ref) => ref.watch(telegramInitDataProvider) != null;
