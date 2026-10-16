import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/integration/dialogs.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'wizard_brand_register.g.dart';

/// Opens the brand registration dialog and answers the new brand's slug, or
/// null when it was dismissed.
///
/// A provider rather than a direct call so a test of the sponsorship step can
/// stand in for the dialog, which has a form and a network behind it.
@Riverpod(keepAlive: true)
Future<String?> Function(BuildContext context) wizardBrandRegister(Ref ref) =>
    showBrandRegisterDialog;
