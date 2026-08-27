import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Hands [text] to the platform as a file.
///
/// This is the native half: there is no DOM to start a download from, so it
/// goes to the share sheet, which is where a file somebody asked for goes on a
/// phone. The web implementation lives in `file_download_web.dart` and is
/// selected via a conditional import (`if (dart.library.js_interop)`),
/// mirroring `core/seo/seo_head.dart`.
///
/// Web deliberately does NOT go through this one: `share_plus` on the web calls
/// `navigator.share()`, which needs a secure context, is absent in Firefox, and
/// does not reliably take files on desktop. A control labelled "Download" has
/// to download.
Future<void> saveTextFile({
  required String filename,
  required String text,
  required String mimeType,
}) async {
  final bytes = Uint8List.fromList(utf8.encode(text));

  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: mimeType, name: filename)],
      fileNameOverrides: [filename],
    ),
  );
}
