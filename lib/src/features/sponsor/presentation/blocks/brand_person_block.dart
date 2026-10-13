import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/messages/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_person_actions.dart';

/// Who is behind the brand.
///
/// The billing member, because they are the one whose own balance carries the
/// brand's money — "behind the sponsor" describes them more truthfully than it
/// does anybody else on the team.
///
/// Which actions show is decided by [sponsorPersonActions]; this only draws
/// them.
class BrandPersonBlock extends StatelessWidget {
  const BrandPersonBlock({
    super.key,
    required this.person,
    required this.message,
    required this.canCreateTournament,
    required this.onOpenProfile,
    required this.onSignInToMessage,
    required this.onCreateTournament,
  });

  final SponsorPerson person;
  final PersonMessageAction message;
  final bool canCreateTournament;
  final VoidCallback onOpenProfile;
  final VoidCallback onSignInToMessage;
  final VoidCallback onCreateTournament;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.person;
    final name = person.name;
    final hasActions = message != .hidden || canCreateTournament;

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Expanded(child: Text(t.title, style: AppText.h2)),
              Pill(child: Text(t.role)),
            ],
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: onOpenProfile,
            child: Row(
              children: [
                UserAvatar(avatarUrl: person.avatarUrl, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: .start,
                    mainAxisSize: .min,
                    children: [
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: .center,
                        children: [
                          if (name != null) Text(name, style: AppText.bodyBold),
                          Text(
                            '@${person.nickname}',
                            style: AppText.bodyBold.copyWith(
                              color: Palette.yellow,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        personRolePhrase(context, person.role),
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (hasActions) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (message == .open)
                  MessageButton(
                    key: E2eKeys.sponsorPersonMessage,
                    userId: person.userId,
                  )
                else if (message == .signIn)
                  _SignInToMessageButton(onPressed: onSignInToMessage),
                if (canCreateTournament)
                  GoldButton(
                    key: E2eKeys.sponsorPersonCreateTournament,
                    onPressed: onCreateTournament,
                    child: Row(
                      mainAxisSize: .min,
                      children: [
                        const Icon(Icons.add_rounded, size: 16),
                        const SizedBox(width: 6),
                        Text(t.createTournament),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// What a guest sees in place of [MessageButton]: the same face, but it leads
/// to sign-in, which brings them back here afterwards.
class _SignInToMessageButton extends StatelessWidget {
  const _SignInToMessageButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return GhostButton(
      key: E2eKeys.sponsorPersonMessage,
      onPressed: onPressed,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.mail_outline_rounded, size: 16),
          const SizedBox(width: 8),
          Text(context.t.messages.message, style: AppText.bodyStrong),
        ],
      ),
    );
  }
}
