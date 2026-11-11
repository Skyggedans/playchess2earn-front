import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/players/integration/players_adapter.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/application/brand_team_controller.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// How long the nickname field waits after the last keystroke before asking
/// who matches. Long enough that "anna" is one request, short enough to feel
/// live.
const memberSearchDebounce = Duration(milliseconds: 250);

/// Fewer characters than this match half the player base, so nobody is asked.
const memberSearchMinLength = 2;

/// Adds a player to the brand's team.
Future<void> showMemberAddDialog(
  BuildContext context, {
  required String slug,
}) => showDialog<void>(
  context: context,
  builder: (_) => MemberAddDialog(slug: slug),
);

/// An Owner names a player by nickname — suggestions help, but any exact
/// nickname works — and gives them a role.
class MemberAddDialog extends HookConsumerWidget {
  const MemberAddDialog({super.key, required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.members;
    final nickname = useTextEditingController();

    // The at-sign comes off here rather than at submit: the field invites one
    // — people type `@anna` — and a search for "@anna" with an add of "anna"
    // were two different questions, so the suggestions came back empty for
    // anybody who typed it.
    final text = _withoutAt(useValueListenable(nickname).text.trim());
    final debounced = useDebounced(text, memberSearchDebounce) ?? '';
    final role = useState<SponsorRole>(.analyst);
    final picked = useState<String?>(null);
    final isBusy = useState(false);
    final error = useState<String?>(null);

    // Watched so the controller outlives the await in [submit].
    ref.watch(brandTeamControllerProvider(slug));

    // The query that has settled, and only while the field still agrees with
    // it: deleting down to one character must not leave the old list up for the
    // length of the debounce.
    final isSearching =
        debounced.length >= memberSearchMinLength &&
        text.length >= memberSearchMinLength &&
        text != picked.value;

    Future<void> submit() async {
      if (isBusy.value || text.isEmpty) return;

      isBusy.value = true;
      error.value = null;

      try {
        await ref
            .read(brandTeamControllerProvider(slug).notifier)
            .add(text, role.value);

        if (context.mounted) Navigator.of(context).pop();
      } catch (failure) {
        if (!context.mounted) return;

        error.value = apiErrorMessageOf(failure) ?? t.actionFailed;
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    final message = error.value;

    return AlertDialog(
      title: Text(t.dialog.title),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              TextField(
                key: E2eKeys.brandMemberAddNickname,
                controller: nickname,
                autofocus: true,
                decoration: InputDecoration(
                  labelText: t.dialog.nickname,
                  hintText: t.dialog.nicknameHint,
                ),
                onSubmitted: (_) => submit(),
              ),
              if (isSearching)
                _Suggestions(
                  query: debounced,
                  onPick: (suggestion) {
                    picked.value = suggestion.nickname;
                    nickname.text = suggestion.nickname;
                  },
                ),
              const SizedBox(height: 14),
              DropdownButtonFormField<SponsorRole>(
                key: E2eKeys.brandMemberAddRole,
                initialValue: role.value,
                decoration: InputDecoration(labelText: t.dialog.role),
                items: [
                  for (final option in SponsorRole.values.where(
                    (option) => option != .unknown,
                  ))
                    DropdownMenuItem(
                      value: option,
                      child: Text(roleLabel(context, option)),
                    ),
                ],
                onChanged: (chosen) => role.value = chosen ?? role.value,
              ),
              if (message != null) ...[
                const SizedBox(height: 12),
                Text(
                  message,
                  style: AppText.caption.copyWith(color: Palette.red),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.dialog.cancel),
        ),
        GoldButton(
          key: E2eKeys.brandMemberAddSubmit,
          onPressed: isBusy.value || text.isEmpty ? null : submit,
          child: Text(t.dialog.add),
        ),
      ],
    );
  }
}

class _Suggestions extends ConsumerWidget {
  const _Suggestions({required this.query, required this.onPick});

  final String query;
  final ValueChanged<PlayerSuggestion> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.members.dialog;
    final found = ref.watch(memberSuggestionsProvider(query)).value;

    if (found == null) return const SizedBox.shrink();

    if (found.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text(t.noPlayer, style: AppText.captionFaint),
      );
    }

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        const SizedBox(height: 6),
        for (final suggestion in found)
          InkWell(
            key: E2eKeys.brandMemberSuggestion(suggestion.nickname),
            onTap: () => onPick(suggestion),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  UserAvatar(
                    avatarUrl: suggestion.avatarUrl,
                    nickname: suggestion.nickname,
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Text(suggestion.nickname, style: AppText.bodyBold),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// A nickname as the player meant it: the field invites a leading `@` and the
/// server knows nothing about one.
String _withoutAt(String text) =>
    text.startsWith('@') ? text.substring(1) : text;
