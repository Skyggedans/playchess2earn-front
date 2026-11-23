import 'package:playchess2earn/src/core/seo/seo_meta.dart';

/// Writes [meta] into the document head. This is the native/no-op default —
/// native builds have no DOM. The web implementation lives in
/// `seo_head_web.dart` and is selected via a conditional import
/// (`if (dart.library.js_interop)`), mirroring the platform.dart pattern.
void applySeoMeta(SeoMeta meta) {}

/// Says on the document which language the page is in, and which way it
/// reads (EG-804): `<html lang="ar" dir="rtl">`. The native no-op; the web
/// writer is in `seo_head_web.dart`.
void writeDocumentLanguage(String lang, {required bool isRtl}) {}
