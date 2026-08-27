import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Saves [text] as a file the browser downloads.
///
/// A blob behind a synthetic `<a download>`: the endpoint that produced this is
/// authenticated, so a plain link — which carries no token — was never an
/// option, and the bytes are already in hand by the time this runs.
Future<void> saveTextFile({
  required String filename,
  required String text,
  required String mimeType,
}) async {
  final bytes = Uint8List.fromList(utf8.encode(text));

  final blob = web.Blob(
    <JSAny>[bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );

  final url = web.URL.createObjectURL(blob);

  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = filename
    ..style.display = 'none';

  web.document.body!.appendChild(anchor);
  anchor.click();
  anchor.remove();

  // A turn later, not inline: Chrome starts the fetch synchronously on click,
  // but Safari has been known to read the URL a tick afterwards.
  scheduleMicrotask(() => web.URL.revokeObjectURL(url));
}
