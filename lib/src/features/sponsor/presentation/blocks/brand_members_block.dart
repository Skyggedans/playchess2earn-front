import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// The brand's team.
///
/// The member holding the budget is marked, because that is the one whose own
/// balance a contribution comes out of — a fact worth being visible to the rest
/// of the team rather than buried in the money card.
class BrandMembersBlock extends StatelessWidget {
  const BrandMembersBlock({
    super.key,
    required this.brand,
    this.isHighlighted = false,
  });

  final Brand brand;

  /// Drawn with a gold edge while the page has just brought the viewer here.
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.members;

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(t.title, style: AppText.h2),
          const SizedBox(height: 6),
          for (final member in brand.members)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  UserAvatar(avatarUrl: member.avatarUrl, size: 32),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('@${member.nickname}', style: AppText.bodyBold),
                  ),
                  if (member.isBilling) ...[
                    Pill(child: Text(t.billing)),
                    const SizedBox(width: 8),
                  ],
                  Text(roleLabel(context, member.role), style: AppText.caption),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
