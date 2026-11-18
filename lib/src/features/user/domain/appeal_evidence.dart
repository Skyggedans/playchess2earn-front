import 'dart:typed_data';

/// How many files one appeal carries — the server's `MAX_FILES`.
const int appealMaxFiles = 5;

/// The ceiling for one file, 10 MiB — the server's `MAX_FILE_BYTES`.
const int appealMaxFileBytes = 10 * 1024 * 1024;

/// What the server takes, by extension. A PGN is plain text on the wire: the
/// server reads `text/plain` and checks the bytes are UTF-8 with no NUL in
/// them, which a PGN always is.
const Map<String, String> _contentTypesByExtension = {
  'jpg': 'image/jpeg',
  'jpeg': 'image/jpeg',
  'png': 'image/png',
  'webp': 'image/webp',
  'pdf': 'application/pdf',
  'txt': 'text/plain',
  'pgn': 'text/plain',
};

/// The extensions the file dialog offers.
List<String> get appealEvidenceExtensions =>
    _contentTypesByExtension.keys.toList();

/// The type a file named [name] is sent as, or null when the server would
/// refuse it.
///
/// Read from the extension rather than sniffed: the server sniffs the bytes
/// anyway, and the point here is only to say "not that kind of file" before a
/// byte is spent uploading it.
String? appealEvidenceContentType(String name) {
  final dot = name.lastIndexOf('.');

  if (dot < 0 || dot == name.length - 1) return null;

  return _contentTypesByExtension[name.substring(dot + 1).toLowerCase()];
}

/// A file the player picked, before anything has been checked.
class PickedEvidence {
  const PickedEvidence({required this.name, required this.bytes});

  final String name;
  final Uint8List bytes;
}

/// A file that passed the client's checks and will be sent.
class AppealEvidenceFile {
  const AppealEvidenceFile({
    required this.name,
    required this.bytes,
    required this.contentType,
  });

  final String name;
  final Uint8List bytes;
  final String contentType;

  int get sizeBytes => bytes.length;
}

/// Why a picked file was left out.
enum AppealEvidenceRejectionReason { empty, tooLarge, wrongType, tooMany }

/// A picked file that was left out, and why.
class AppealEvidenceRejection {
  const AppealEvidenceRejection({required this.name, required this.reason});

  final String name;
  final AppealEvidenceRejectionReason reason;
}

/// What came of checking a pick against the files already chosen.
class AppealEvidenceSelection {
  const AppealEvidenceSelection({
    required this.accepted,
    required this.rejected,
  });

  final List<AppealEvidenceFile> accepted;
  final List<AppealEvidenceRejection> rejected;
}

/// Checks [picked] against the server's rules, given [alreadyChosen] files.
///
/// The same rules the server applies, applied first so a 40 MB video is
/// refused in the browser rather than after a minute of uploading: empty,
/// over 10 MB, not an image, PDF or text file, or past the fifth file. The
/// server checks again — a client is only a claim.
AppealEvidenceSelection checkAppealEvidence(
  List<PickedEvidence> picked, {
  required int alreadyChosen,
  int maxFiles = appealMaxFiles,
  int maxFileBytes = appealMaxFileBytes,
}) {
  final accepted = <AppealEvidenceFile>[];
  final rejected = <AppealEvidenceRejection>[];

  for (final file in picked) {
    final contentType = appealEvidenceContentType(file.name);
    final size = file.bytes.length;

    final AppealEvidenceRejectionReason? reason = switch (contentType) {
      _ when size == 0 => .empty,
      _ when size > maxFileBytes => .tooLarge,
      null => .wrongType,
      _ when alreadyChosen + accepted.length >= maxFiles => .tooMany,
      _ => null,
    };

    if (reason == null && contentType != null) {
      accepted.add(
        AppealEvidenceFile(
          name: file.name,
          bytes: file.bytes,
          contentType: contentType,
        ),
      );

      continue;
    }

    rejected.add(
      AppealEvidenceRejection(name: file.name, reason: reason ?? .wrongType),
    );
  }

  return AppealEvidenceSelection(accepted: accepted, rejected: rejected);
}

/// Opens the device's file dialog for appeal evidence.
///
/// An interface so the form can be tested without a platform dialog.
abstract interface class AppealEvidencePicker {
  /// The files chosen, or an empty list when the dialog was closed.
  Future<List<PickedEvidence>> pick();
}
