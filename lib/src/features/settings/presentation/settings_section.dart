import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';

/// The Settings screen sections, in sidebar order (mockup `ST_SECTIONS`).
enum SettingsSection {
  profile(Icons.person_outline_rounded),
  game(Icons.grid_view_rounded),
  privacy(Icons.shield_outlined),
  notifications(Icons.notifications_none_rounded),
  payments(Icons.schedule_rounded),
  responsiblePlay(Icons.favorite_border_rounded),
  security(Icons.settings_outlined),
  closeAccount(Icons.flag_outlined, isDanger: true);

  const SettingsSection(this.icon, {this.isDanger = false});

  final IconData icon;

  /// Rendered in red in the sidebar (the close-account section).
  final bool isDanger;

  /// The URL slug under `/settings/…` for this section.
  String get slug => switch (this) {
    .profile => 'profile',
    .game => 'game',
    .privacy => 'privacy',
    .notifications => 'notifications',
    .payments => 'payments',
    .responsiblePlay => 'responsible-play',
    .security => 'security',
    .closeAccount => 'close-account',
  };

  /// Resolve a URL slug back to a section, defaulting to [profile] for a
  /// missing or unknown slug (e.g. bare `/settings`).
  static SettingsSection fromSlug(String? slug) =>
      values.firstWhere((s) => s.slug == slug, orElse: () => profile);

  String label(BuildContext context) {
    final t = context.t.settings.nav;

    return switch (this) {
      .profile => t.profile,
      .game => t.game,
      .privacy => t.privacy,
      .notifications => t.notifications,
      .payments => t.payments,
      .responsiblePlay => t.responsiblePlay,
      .security => t.security,
      .closeAccount => t.closeAccount,
    };
  }
}
