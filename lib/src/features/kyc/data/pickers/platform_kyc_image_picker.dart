import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:playchess2earn/src/features/kyc/domain/kyc_image_picker.dart';

/// The device's own pickers. On the web `image_picker`'s camera source is a
/// file input with `capture`: a phone opens the camera, a desktop browser
/// offers a file dialog.
class PlatformKycImagePicker implements KycImagePicker {
  PlatformKycImagePicker({
    Future<XFile?> Function()? camera,
    Future<KycPickedImage?> Function()? file,
  }) : _camera = camera ?? _openCamera,
       _file = file ?? _chooseFile;

  final Future<XFile?> Function() _camera;
  final Future<KycPickedImage?> Function() _file;

  @override
  Future<KycPickedImage?> pickDocument() => _file();

  @override
  Future<KycPickedImage?> takeSelfie() async {
    final XFile? shot;

    // Whatever stops the camera, the player can still choose a photo: a
    // PlatformException for a denied permission (Android declares CAMERA, so
    // it needs a runtime grant) or no camera at all, and on a desktop with no
    // camera delegate a StateError or an UnimplementedError.
    try {
      shot = await _camera();
    } on Exception {
      return _file();
    } on StateError {
      return _file();
    } on UnimplementedError {
      return _file();
    }

    if (shot == null) return null;

    return KycPickedImage(bytes: await shot.readAsBytes(), name: shot.name);
  }

  static Future<XFile?> _openCamera() =>
      ImagePicker().pickImage(source: .camera, preferredCameraDevice: .front);

  static Future<KycPickedImage?> _chooseFile() async {
    final picked = await FilePicker.platform.pickFiles(
      type: .custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png'],
      withData: true,
    );

    final file = picked?.files.firstOrNull;
    final bytes = file?.bytes;

    if (file == null || bytes == null) return null;

    return KycPickedImage(bytes: bytes, name: file.name);
  }
}
