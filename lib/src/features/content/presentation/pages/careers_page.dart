import 'dart:async';

import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/support_contact.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/content/presentation/widgets/content_column.dart';
import 'package:url_launcher/url_launcher.dart';

/// The careers page (`/careers`): who we are, how we work, and — said plainly
/// rather than dressed up as a listing — that nothing is open right now.
///
/// The address is the one every "Contact support" writes to; one mailbox for
/// the company until there is a reason for two.
class CareersPage extends StatelessWidget {
  const CareersPage({super.key});

  /// Where "Write to" leads.
  static final Uri writeToUs = Uri(scheme: 'mailto', path: supportEmail);

  @override
  Widget build(BuildContext context) {
    final t = context.t.content.careers;

    return ContentColumn(
      children: [
        ContentMasthead(
          icon: Icons.groups_outlined,
          title: t.title,
          lede: t.lede,
        ),
        const SizedBox(height: 24),
        PfCard(title: t.who.title, child: ContentParagraph(t.who.body)),
        const SizedBox(height: 14),
        PfCard(
          title: t.how.title,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              for (final (index, point) in t.how.points.indexed)
                _Point(text: point, isLast: index == t.how.points.length - 1),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PfCard(
          title: t.openings.title,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              ContentParagraph(t.openings.body),
              const SizedBox(height: 14),
              Wrap(
                crossAxisAlignment: .center,
                children: [
                  Text('${t.write} ', style: AppText.caption),
                  const _MailLink(),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Point extends StatelessWidget {
  const _Point({required this._text, required this._isLast});

  final String _text;
  final bool _isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: _isLast ? 0 : 10),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 3),
            child: Icon(Icons.check_rounded, size: 15, color: Palette.yellow),
          ),
          const SizedBox(width: 10),
          Expanded(child: ContentParagraph(_text)),
        ],
      ),
    );
  }
}

/// The address itself, as a link — what a reader copies is what the link
/// opens.
class _MailLink extends StatelessWidget {
  const _MailLink();

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => unawaited(
          launchUrl(CareersPage.writeToUs, mode: .externalApplication),
        ),
        child: Text(
          supportEmail,
          style: AppText.captionStrong.copyWith(
            color: Palette.yellow,
            decoration: .underline,
            decorationColor: Palette.yellow,
          ),
        ),
      ),
    );
  }
}
