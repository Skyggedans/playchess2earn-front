import 'package:playchess2earn/src/core/seo/seo_meta.dart';
import 'package:web/web.dart' as web;

/// Writes [meta] into the live document head: title, description, canonical and
/// the Open Graph / Twitter tags. Each tag is upserted by selector, so repeated
/// client-side navigations update it in place rather than appending duplicates,
/// and the static brand defaults in web/index.html are overwritten (not
/// doubled) once the app boots.
void applySeoMeta(SeoMeta meta) {
  final document = web.document;

  document.title = meta.title;

  _setMetaByName(document, 'description', meta.description);
  _setMetaByProperty(document, 'og:title', meta.title);
  _setMetaByProperty(document, 'og:description', meta.description);
  _setMetaByProperty(document, 'og:type', meta.ogType);
  _setMetaByName(document, 'twitter:title', meta.title);
  _setMetaByName(document, 'twitter:description', meta.description);

  final canonical = meta.canonicalUrl;

  if (canonical != null) {
    _setMetaByProperty(document, 'og:url', canonical);
    _setCanonical(document, canonical);
  }

  final ogImage = meta.ogImageUrl;

  if (ogImage != null) {
    _setMetaByProperty(document, 'og:image', ogImage);
    _setMetaByName(document, 'twitter:image', ogImage);
  }
}

void _setMetaByName(web.Document document, String name, String content) =>
    _upsertMeta(document, 'meta[name="$name"]', 'name', name, content);

void _setMetaByProperty(
  web.Document document,
  String property,
  String content,
) => _upsertMeta(
  document,
  'meta[property="$property"]',
  'property',
  property,
  content,
);

void _upsertMeta(
  web.Document document,
  String selector,
  String keyAttr,
  String keyValue,
  String content,
) {
  final existing = document.querySelector(selector);

  if (existing != null) {
    existing.setAttribute('content', content);

    return;
  }

  final element = document.createElement('meta');
  element.setAttribute(keyAttr, keyValue);
  element.setAttribute('content', content);
  document.head?.appendChild(element);
}

void _setCanonical(web.Document document, String href) {
  final existing = document.querySelector('link[rel="canonical"]');

  if (existing != null) {
    existing.setAttribute('href', href);

    return;
  }

  final link = document.createElement('link');
  link.setAttribute('rel', 'canonical');
  link.setAttribute('href', href);
  document.head?.appendChild(link);
}

/// Says on the document which language the page is in, and which way it
/// reads (EG-804): `<html lang="ar" dir="rtl">`, so a screen reader speaks it
/// in the right voice, a browser offers to translate only what is not, and a
/// crawler indexes the page under its language. Flutter draws the page itself,
/// so `dir` mirrors nothing on its own — the app's `Directionality` does that.
void writeDocumentLanguage(String lang, {required bool isRtl}) {
  final root = web.document.documentElement;

  root?.setAttribute('lang', lang);
  root?.setAttribute('dir', isRtl ? 'rtl' : 'ltr');
}
