/// What an uploaded file really is, by its first bytes.
///
/// The server sniffs these too and is the authority. This exists so a phone's
/// default HEIC can be named and explained here — "iPhone photos are HEIC,
/// change this setting" is something somebody can act on, and the server's
/// honest "that is not an image type we can read" is not.
///
/// Returns null when the bytes match nothing known.
String? sniffImageContentType(List<int> bytes) {
  if (bytes.length < 12) return null;

  int at(int index) => bytes[index] & 0xFF;

  if (at(0) == 0xFF && at(1) == 0xD8 && at(2) == 0xFF) return 'image/jpeg';

  if (at(0) == 0x89 && at(1) == 0x50 && at(2) == 0x4E && at(3) == 0x47) {
    return 'image/png';
  }

  final riff = String.fromCharCodes(bytes.sublist(0, 4));
  final webp = String.fromCharCodes(bytes.sublist(8, 12));

  if (riff == 'RIFF' && webp == 'WEBP') return 'image/webp';

  // An ISO-BMFF brand box. HEIC and HEIF both land here, and neither decodes
  // anywhere in this stack.
  final brand = String.fromCharCodes(bytes.sublist(4, 12));

  const heifBrands = ['heic', 'heix', 'mif1', 'heif'];

  if (brand.startsWith('ftyp') && heifBrands.any(brand.contains)) {
    return 'image/heic';
  }

  return null;
}
