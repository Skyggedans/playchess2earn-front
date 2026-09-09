import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';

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
import 'package:playchess2earn/src/features/shared/domain/image_kind.dart';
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
    // `.value` is null both while loading AND after a failure, so the section
    // used to spin forever on a refused /user/@me. Every other section here
    // already tells the two apart.
    return ref
        .watch(currentUserProvider)
        .when(
          loading: () => const SettingsLoadingCard(),
          error: (_, _) => SettingsErrorCard(
            onRetry: () => ref.invalidate(currentUserProvider),
          ),
          data: (user) => user == null
              ? const SettingsLoadingCard()
              : _ProfileForm(user: user),
        );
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
    final isUploadingAvatar = useState(false);
    final avatarError = useState<String?>(null);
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

      // save() is invoked from a Timer, so nothing is there to catch what it
      // throws: a refused PUT used to lose the edit without a single toast.
      try {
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
      } catch (_) {
        ref.read(settingsSaveFailedTickProvider.notifier).bump();
      }
    }

    void scheduleSave() {
      debounce.value?.cancel();
      debounce.value = Timer(_saveDebounce, save);
    }

    final countries = context.t.common.countries;

    final countryOptions =
        countryCodes.map((code) => (code, countries[code] ?? code)).toList()
          ..sort((a, b) => a.$2.compareTo(b.$2));

    /// Everything the client can tell before spending an upload on it.
    ///
    /// The server checks all of this too — it has to, since nothing stops a
    /// caller skipping the app. Doing it here as well is about the answer being
    /// useful: "iPhone photos are HEIC, save it as JPEG" is something a person
    /// can act on, and it arrives before a slow upload rather than after one.
    Future<String?> refuse(Uint8List bytes) async {
      if (bytes.length > _avatarMaxBytes) {
        return t.avatarTooBig(
          size: _megabytes(bytes.length),
          limit: _megabytes(_avatarMaxBytes),
        );
      }

      final contentType = sniffImageContentType(bytes);

      if (contentType == 'image/heic') return t.avatarHeic;

      if (contentType == 'image/webp') return t.avatarWebp;

      // Deliberately says nothing about the extension. The picker only offers
      // jpg/jpeg/png, so the extension is always one of those — and when the
      // bytes match nothing, the extension is precisely the thing that lied.
      // Repeating it produced "That file is a png. Choose a JPEG or PNG."
      if (contentType == null) return t.avatarWrongType;

      // Decoding is the dimension check and the "is this really an image"
      // check at once, and a picture under two megabytes decodes in
      // milliseconds.
      final image = await ui.instantiateImageCodec(bytes);
      final frame = await image.getNextFrame();
      final side = frame.image.width > frame.image.height
          ? frame.image.width
          : frame.image.height;

      frame.image.dispose();
      image.dispose();

      if (side > _avatarMaxDimension) {
        return t.avatarTooLarge(limit: _avatarMaxDimension);
      }

      return null;
    }

    Future<void> pickAvatar() async {
      avatarError.value = null;

      final picked = await FilePicker.platform.pickFiles(
        type: .custom,
        allowedExtensions: const ['jpg', 'jpeg', 'png'],
        withData: true,
      );

      final file = picked?.files.firstOrNull;
      final bytes = file?.bytes;

      if (bytes == null) return;

      final refusal = await refuse(bytes);

      if (refusal != null) {
        avatarError.value = refusal;

        return;
      }

      isUploadingAvatar.value = true;

      try {
        await ref
            .read(profileActionsProvider.notifier)
            .uploadAvatar(
              bytes: bytes,
              filename: file?.name ?? 'avatar',
              // Sniffed, never guessed from the extension: the server checks
              // the declared type against the bytes and refuses a wrong claim.
              contentType: sniffImageContentType(bytes)!,
            );
      } on AvatarRejectedException {
        avatarError.value = t.avatarRejected;
      } catch (_) {
        avatarError.value = t.avatarFailed;
      } finally {
        isUploadingAvatar.value = false;
      }
    }

    Future<void> removeAvatar() async {
      avatarError.value = null;
      isUploadingAvatar.value = true;

      try {
        await ref.read(profileActionsProvider.notifier).removeAvatar();
      } catch (_) {
        avatarError.value = t.avatarFailed;
      } finally {
        isUploadingAvatar.value = false;
      }
    }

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
            TileAvatar(name: user.nickname, imageUrl: user.avatarUrl, size: 64),
            const SizedBox(width: 16),
            GhostButton(
              onPressed: isUploadingAvatar.value ? null : pickAvatar,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                mainAxisSize: .min,
                children: [
                  const Icon(Icons.photo_camera_outlined, size: 14),
                  const SizedBox(width: 7),
                  Text(
                    isUploadingAvatar.value
                        ? t.uploadingAvatar
                        : t.changeAvatar,
                    style: AppText.captionStrong,
                  ),
                ],
              ),
            ),
            // Hidden when there is nothing to remove: a button that removes
            // nothing is the same kind of lie as a stat that invents a number.
            if ((user.avatarUrl ?? '').isNotEmpty) ...[
              const SizedBox(width: 8),
              GhostButton(
                onPressed: isUploadingAvatar.value ? null : removeAvatar,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: Text(t.removeAvatar, style: AppText.captionStrong),
              ),
            ],
          ],
        ),
        if (avatarError.value != null) ...[
          const SizedBox(height: 8),
          Text(
            avatarError.value!,
            // Not the page's save toast: "your picture is 9 MB" is not the same
            // sentence as "couldn't save", and only one of them can be acted on.
            style: AppText.caption.copyWith(color: Palette.red),
          ),
        ],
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

/// Mirrors the server's own cap (`UserService.AVATAR_MAX_BYTES`). Named on both
/// sides rather than shared, because the client's job here is a faster and
/// friendlier "no", not the authority.
const int _avatarMaxBytes = 2 * 1024 * 1024;
const int _avatarMaxDimension = 2048;

String _megabytes(int bytes) => (bytes / (1024 * 1024)).toStringAsFixed(1);
