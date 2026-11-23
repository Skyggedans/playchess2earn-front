import 'package:playchess2earn/src/core/support/support_chat.dart';
import 'package:playchess2earn/src/core/support/support_chat_bridge.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/support/support_chat_bridge_web.dart';
import 'package:playchess2earn/src/core/support_contact.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:url_launcher/url_launcher.dart';

part 'support.g.dart';

/// Opens a link outside the app; injectable so a test can see the mail that
/// would have gone.
typedef UrlOpener = Future<bool> Function(Uri uri);

/// The chat widget on this platform. Kept for the session: it holds the one
/// script tag and the button's last asked-for visibility.
@Riverpod(keepAlive: true)
SupportChatBridge supportChatBridge(Ref ref) => createSupportChatBridge();

/// Every "Contact support" in the app goes through here.
@riverpod
SupportContact supportContact(Ref ref) =>
    SupportContact(ref.watch(supportChatBridgeProvider));

/// The chat where there is one, the mail where there is not.
class SupportContact {
  SupportContact(this._chat, {this._openUrl = _openExternally});

  final SupportChatBridge _chat;
  final UrlOpener _openUrl;

  /// Opens the chat with [subject] noted for the person answering, or — off
  /// the web, or when the widget will not load — the mail it replaces, with
  /// [subject] and [body] filled in.
  Future<void> contact({String? subject, String? body}) async {
    if (await _chat.open(subject: subject)) return;

    await _openUrl(supportMailto(subject: subject, body: body));
  }
}

Future<bool> _openExternally(Uri uri) =>
    launchUrl(uri, mode: .externalApplication);
