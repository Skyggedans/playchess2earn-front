import 'package:file_picker/file_picker.dart';
import 'package:playchess2earn/src/features/shared/domain/image_kind.dart';

/// What the file picker handed back for a brand logo, already checked.
///
/// The brand kit and the wizard's logo box pick the same way and refuse the
/// same files; one place decides what a logo may be, so the two never
/// disagree about a file.
sealed class BrandLogoPick {
  const BrandLogoPick();
}

/// The organizer closed the picker without choosing.
class BrandLogoCancelled extends BrandLogoPick {
  const BrandLogoCancelled();
}

/// Over the size the server accepts.
class BrandLogoTooBig extends BrandLogoPick {
  const BrandLogoTooBig();
}

/// Not a PNG or a JPEG — WebP included, which the server does not resize.
class BrandLogoWrongType extends BrandLogoPick {
  const BrandLogoWrongType();
}

/// A file the server will take.
class BrandLogoFile extends BrandLogoPick {
  const BrandLogoFile({
    required this.bytes,
    required this.filename,
    required this.contentType,
  });

  final List<int> bytes;
  final String filename;
  final String contentType;
}

/// 512 KiB, matching `SponsorProperties.logoMaxBytes`.
const int brandLogoMaxBytes = 524288;

// No WebP: the server has no reader for it, so one was sniffed as genuine
// and then refused as unreadable.
const List<String> _extensions = ['png', 'jpg', 'jpeg'];

/// Opens the file picker for a brand logo and checks what came back.
Future<BrandLogoPick> pickBrandLogo() async {
  final picked = await FilePicker.platform.pickFiles(
    type: .custom,
    allowedExtensions: _extensions,
    withData: true,
  );

  final file = picked?.files.singleOrNull;
  final bytes = file?.bytes;

  if (bytes == null) return const BrandLogoCancelled();

  if (bytes.length > brandLogoMaxBytes) return const BrandLogoTooBig();

  final contentType = sniffImageContentType(bytes);

  // Named by what the server can read, not by what is known to be wrong: a
  // HEIC was sniffed as genuine, let through, and refused on arrival.
  if (contentType == null ||
      (contentType != 'image/png' && contentType != 'image/jpeg')) {
    return const BrandLogoWrongType();
  }

  return BrandLogoFile(
    bytes: bytes,
    filename: file?.name ?? 'logo',
    contentType: contentType,
  );
}
