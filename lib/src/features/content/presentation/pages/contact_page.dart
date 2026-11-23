import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/support_contact.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/content/presentation/widgets/content_column.dart';
import 'package:url_launcher/url_launcher.dart';

/// The contact page (`/contact`): every way to reach us, in one place — the
/// live chat, the one mailbox, and the brands' door.
///
/// Public and indexed: payment providers, app stores and search engines look
/// for a page like this, and it is the way in for a visitor whose browser
/// blocks the chat widget or who has no mail client to open a `mailto:`.
class ContactPage extends StatelessWidget {
  const ContactPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.content.contact;

    return ContentColumn(
      children: [
        ContentMasthead(
          icon: Icons.mail_outline_rounded,
          title: t.title,
          lede: t.lede,
        ),
        const SizedBox(height: 24),
        PfCard(
          title: t.chat.title,
          child: Column(
            crossAxisAlignment: .start,
            children: [
              ContentParagraph(t.chat.body),
              const SizedBox(height: 14),
              const _OpenChatButton(),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PfCard(
          title: t.email.title,
          child: Column(
            crossAxisAlignment: .start,
            children: [
              ContentParagraph(t.email.body),
              const SizedBox(height: 14),
              const Wrap(
                spacing: 14,
                runSpacing: 8,
                crossAxisAlignment: .center,
                children: [_MailLink(), _CopyAddressButton()],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        PfCard(
          title: t.sponsorship.title,
          child: Column(
            crossAxisAlignment: .start,
            children: [
              ContentParagraph(t.sponsorship.body),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  GhostButton(
                    onPressed: () => const SponsorsRoute().go(context),
                    child: Text(t.sponsorship.see, style: AppText.actionStrong),
                  ),
                  GhostButton(
                    onPressed: () => unawaited(
                      launchUrl(sponsorshipMailto, mode: .externalApplication),
                    ),
                    child: Text(
                      t.sponsorship.write,
                      style: AppText.actionStrong,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Opens the support chat — or, where it will not load, the mail it replaces.
class _OpenChatButton extends ConsumerWidget {
  const _OpenChatButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GoldButton(
      onPressed: () => unawaited(ref.read(supportContactProvider).contact()),
      child: Text(
        context.t.content.contact.chat.cta,
        style: AppText.actionStrong,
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
        onTap: () =>
            unawaited(launchUrl(supportMailto(), mode: .externalApplication)),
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

/// Puts the address on the clipboard, for whoever writes from a web mail
/// rather than a mail app, and says so for a moment.
class _CopyAddressButton extends HookWidget {
  const _CopyAddressButton();

  @override
  Widget build(BuildContext context) {
    final t = context.t.content.contact.email;
    final hasCopied = useState(false);

    Future<void> copy() async {
      await Clipboard.setData(const ClipboardData(text: supportEmail));

      hasCopied.value = true;

      await Future<void>.delayed(const Duration(milliseconds: 1800));

      if (context.mounted) hasCopied.value = false;
    }

    return TextButton.icon(
      onPressed: () => unawaited(copy()),
      icon: Icon(
        hasCopied.value ? Icons.check_rounded : Icons.copy_rounded,
        size: 15,
        color: Palette.yellow,
      ),
      label: Text(
        hasCopied.value ? t.copied : t.copy,
        style: AppText.captionStrong.copyWith(color: Palette.yellow),
      ),
    );
  }
}
