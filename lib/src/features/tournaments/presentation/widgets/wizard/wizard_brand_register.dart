import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/sponsor/integration/dialogs.dart';

/// Opens the brand registration dialog and answers the new brand's slug, or
/// null when it was dismissed.
///
/// A provider rather than a direct call so a test of the sponsorship step can
/// stand in for the dialog, which has a form and a network behind it.
final wizardBrandRegisterProvider =
    Provider<Future<String?> Function(BuildContext context)>(
      (ref) => showBrandRegisterDialog,
    );
