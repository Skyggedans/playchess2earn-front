import 'package:playchess2earn/src/features/kyc/data/pickers/platform_kyc_image_picker.dart';
import 'package:playchess2earn/src/features/kyc/domain/kyc_image_picker.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'kyc_image_picker_provider.g.dart';

/// Overridable: a test, or the end-to-end run, replaces the device pickers.
@riverpod
KycImagePicker kycImagePicker(Ref ref) => PlatformKycImagePicker();
