// The settings widget kit, for features that render a settings section of
// their own.
//
// Consumer: the `responsible` feature, whose Responsible play section is hosted
// inside the settings page but owns its own domain, API and cross-feature
// surface. `tool/check_feature_boundaries.sh` forbids it importing
// `settings/presentation` directly, and rightly — this is the deliberate,
// named seam instead.
//
// And the push/email matrix itself. Consumer: the notifications feature, whose
// bell dropdown opens it as its second panel.
export 'package:playchess2earn/src/features/settings/presentation/widgets/sections/notifications_section.dart'
    show NotificationPrefsMatrix;
export 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart'
    show SettingsCard, SettingsChip, SettingsRow;
export 'package:playchess2earn/src/features/settings/presentation/widgets/settings_fields.dart'
    show SettingsFieldLabel, SettingsSelect, SettingsTextField;
export 'package:playchess2earn/src/features/settings/presentation/widgets/settings_segmented.dart'
    show SettingsSegmented;
export 'package:playchess2earn/src/features/settings/presentation/widgets/settings_status_cards.dart'
    show SettingsErrorCard, SettingsLoadingCard;
