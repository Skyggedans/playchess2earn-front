import 'package:playchess2earn/src/core/utils/file_download.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/utils/file_download_web.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'file_saver.g.dart';

/// Hands a text file to the platform: a browser download on the web, the share
/// sheet everywhere else.
typedef FileSaver =
    Future<void> Function({
      required String filename,
      required String text,
      required String mimeType,
    });

/// The platform's file saver, behind a provider so a widget test can watch what
/// a download button actually produces without writing to a disk or reaching
/// for a plugin that is not registered under `flutter test`.
@riverpod
FileSaver fileSaver(Ref ref) => saveTextFile;
