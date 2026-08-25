import 'dart:async';

import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_fields.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_status_cards.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/country_codes.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/profile.dart';

/// Text edits are saved this long after the last keystroke.
const Duration _saveDebounce = Duration(milliseconds: 600);

/// Settings → Profile: avatar, identity fields, country and the about-me bio,
/// autosaved to the real profile (`PUT /user/@me`).
class ProfileSection extends ConsumerWidget {
  const ProfileSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider).value;

    if (user == null) {
      return const SettingsLoadingCard();
    }

    return _ProfileForm(user: user);
  }
}

class _ProfileForm extends HookConsumerWidget {
  // Keyed by the user id so the controllers survive the current-user refetch
  // that follows every save (same id → same element → no text clobbering).
  _ProfileForm({required this.user}) : super(key: ValueKey(user.id));

  final User user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.settings.profile;
    final usernameController = useTextEditingController(text: user.nickname);

    final firstNameController = useTextEditingController(
      text: user.firstName ?? '',
    );

    final lastNameController = useTextEditingController(
      text: user.lastName ?? '',
    );

    final bioController = useTextEditingController(text: user.bio ?? '');
    final country = useState<String?>(user.country);
    final debounce = useRef<Timer?>(null);

    useEffect(
      () =>
          () => debounce.value?.cancel(),
      const [],
    );

    Future<void> save() async {
      String? valueOf(TextEditingController controller) {
        final text = controller.text.trim();

        return text.isEmpty ? null : text;
      }

      await ref
          .read(profileActionsProvider.notifier)
          .updateProfile(
            nickname: user.nickname,
            country: country.value,
            bio: valueOf(bioController),
            firstName: valueOf(firstNameController),
            lastName: valueOf(lastNameController),
          );

      ref.read(settingsSavedTickProvider.notifier).bump();
    }

    void scheduleSave() {
      debounce.value?.cancel();
      debounce.value = Timer(_saveDebounce, save);
    }

    final countries = context.t.common.countries;

    final countryOptions =
        countryCodes.map((code) => (code, countries[code] ?? code)).toList()
          ..sort((a, b) => a.$2.compareTo(b.$2));

    return SettingsCard(
      title: t.title,
      trailing: Text(
        t.hint,
        style: AppText.caption.copyWith(color: Palette.inkFaint),
      ),
      children: [
        const SizedBox(height: 10),
        Row(
          children: [
            TileAvatar(name: user.nickname, size: 64),
            const SizedBox(width: 16),
            GhostButton(
              onPressed: () {},
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                mainAxisSize: .min,
                children: [
                  const Icon(Icons.photo_camera_outlined, size: 14),
                  const SizedBox(width: 7),
                  Text(t.changeAvatar, style: AppText.captionStrong),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GhostButton(
              onPressed: () {},
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Text(t.removeAvatar, style: AppText.captionStrong),
            ),
          ],
        ),
        const SizedBox(height: 18),
        _FieldsGrid(
          children: [
            Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                SettingsFieldLabel(text: t.username),
                SettingsTextField(
                  controller: usernameController,
                  isEnabled: false,
                  tooltip: t.usernameLocked,
                ),
              ],
            ),
            Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                SettingsFieldLabel(text: t.country),
                SettingsSelect(
                  options: countryOptions,
                  selected: country.value,
                  hintText: t.countryHint,
                  onSelect: (code) {
                    country.value = code;

                    scheduleSave();
                  },
                ),
              ],
            ),
            Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                SettingsFieldLabel(text: t.firstName),
                SettingsTextField(
                  controller: firstNameController,
                  onChanged: (_) => scheduleSave(),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                SettingsFieldLabel(text: t.lastName),
                SettingsTextField(
                  controller: lastNameController,
                  onChanged: (_) => scheduleSave(),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 14),
        SettingsFieldLabel(text: t.aboutMe),
        SettingsTextField(
          controller: bioController,
          maxLines: 5,
          onChanged: (_) => scheduleSave(),
        ),
      ],
    );
  }
}

/// A two-column field grid that collapses to one column when narrow
/// (mockup `.st-grid2`).
class _FieldsGrid extends StatelessWidget {
  const _FieldsGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.isNarrowerThan(Breakpoints.smallPhone)) {
          return Column(
            crossAxisAlignment: .stretch,
            spacing: 14,
            children: children,
          );
        }

        final rows = children
            .slices(2)
            .map(
              (pair) => Row(
                crossAxisAlignment: .start,
                children: [
                  Expanded(child: pair[0]),
                  const SizedBox(width: 14),
                  Expanded(
                    child: pair.length > 1 ? pair[1] : const SizedBox.shrink(),
                  ),
                ],
              ),
            );

        return Column(
          crossAxisAlignment: .stretch,
          spacing: 14,
          children: rows.toList(),
        );
      },
    );
  }
}
