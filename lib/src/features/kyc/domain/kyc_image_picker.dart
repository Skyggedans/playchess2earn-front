import 'dart:typed_data';

/// A photograph the player chose or took, with the name it carries.
class KycPickedImage {
  const KycPickedImage({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;
}

/// Where the identity photographs come from. A port so a widget test, and the
/// end-to-end run that cannot open a camera, can hand the tile a file instead.
abstract interface class KycImagePicker {
  /// The ID document: a JPEG or PNG chosen from the device.
  Future<KycPickedImage?> pickDocument();

  /// The selfie: taken with the camera, falling back to choosing a file when
  /// the camera cannot be opened. Null when the player backs out.
  Future<KycPickedImage?> takeSelfie();
}
