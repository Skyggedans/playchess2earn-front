import 'package:flutter/widgets.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

extension L18n on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
