import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The organizer's private-tournament link.
///
/// Shown only to the organizer: the slug is the whole security of a private
/// event, so it travels to the one person entitled to hand it out and to
/// nobody who merely opened the page.
class InviteBlock extends HookWidget {
  const InviteBlock({super.key, required this._slug});

  final String _slug;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.invite;
    final hasCopied = useState(false);
    final link = '${_origin()}/t/$_slug';

    Future<void> copy() async {
      await Clipboard.setData(ClipboardData(text: link));

      hasCopied.value = true;

      await Future<void>.delayed(const Duration(milliseconds: 1800));

      if (context.mounted) hasCopied.value = false;
    }

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              const Icon(Icons.lock_rounded, size: 16, color: Palette.yellow),
              const SizedBox(width: 8),
              Text(t.title, style: AppText.h3),
            ],
          ),
          const SizedBox(height: 4),
          Text(t.subtitle, style: AppText.captionFaint),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Palette.navy3,
                    borderRadius: AppRadii.brSm,
                    border: Border.all(color: Palette.line),
                  ),
                  child: Text(
                    link,
                    style: AppText.caption,
                    overflow: .ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              hasCopied.value
                  ? GhostButton(
                      onPressed: null,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Text(t.copied),
                    )
                  : GoldButton(
                      onPressed: copy,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Text(t.copy),
                    ),
            ],
          ),
        ],
      ),
    );
  }

  /// The site the link should point at.
  ///
  /// On the web that is wherever the app is actually served from, so a staging
  /// build hands out staging links rather than production ones. Off the web
  /// `Uri.base` is a file path, so fall back to the canonical site.
  static String _origin() {
    final base = Uri.base;

    return base.scheme == 'http' || base.scheme == 'https'
        ? base.origin
        : _site;
  }

  static const String _site = 'https://playchess2earn.com';
}
