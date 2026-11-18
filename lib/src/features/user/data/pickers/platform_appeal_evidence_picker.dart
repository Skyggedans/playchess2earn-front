import 'package:file_picker/file_picker.dart';
import 'package:playchess2earn/src/features/user/domain/appeal_evidence.dart';

/// The device's own file dialog, several files at once, offering only the
/// kinds the server takes. What comes back is checked by
/// [checkAppealEvidence] — the dialog's filter is a convenience, not a rule.
class PlatformAppealEvidencePicker implements AppealEvidencePicker {
  const PlatformAppealEvidencePicker();

  @override
  Future<List<PickedEvidence>> pick() async {
    final picked = await FilePicker.platform.pickFiles(
      type: .custom,
      allowedExtensions: appealEvidenceExtensions,
      allowMultiple: true,
      withData: true,
    );

    return [
      for (final file in picked?.files ?? const <PlatformFile>[])
        if (file.bytes case final bytes?)
          PickedEvidence(name: file.name, bytes: bytes),
    ];
  }
}
