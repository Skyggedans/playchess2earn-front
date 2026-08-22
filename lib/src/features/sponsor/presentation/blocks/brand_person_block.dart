import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// Who is behind the brand.
///
/// The billing member, because they are the one whose own balance carries the
/// brand's money — "behind the sponsor" describes them more truthfully than it
/// does anybody else on the team.
class BrandPersonBlock extends StatelessWidget {
  const BrandPersonBlock({
    super.key,
    required this.person,
    required this.onOpenProfile,
  });

  final SponsorPerson person;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.person;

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
                      Text(
                        '@${person.nickname}',
                        style: AppText.bodyBold.copyWith(color: Palette.yellow),
                      ),
                      const SizedBox(height: 2),
                      Text(t.description, style: AppText.caption),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
