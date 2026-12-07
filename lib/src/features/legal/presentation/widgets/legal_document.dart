import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/home/integration/widgets.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';

/// The measure a legal document is set to: about seventy characters of body
/// copy, which is where long reading stays comfortable.
const double _readingWidth = 720;

/// One legal document, full-bleed, in a single readable column: the logo, the
/// title, the draft notice and its date, an introduction, then the numbered
/// sections.
///
/// Full-bleed for the reason the eligible-jurisdictions page is: it is read from
/// the auth pages and from behind every wall the shell puts up, so it brings
/// its own chrome rather than borrowing an app bar it may not be shown in.
/// There is no in-app way back — that is the browser's button.
class LegalDocument extends StatelessWidget {
  const LegalDocument({
    super.key,
    required this._title,
    required this._intro,
    required this._sections,
    this._lastUpdated,
  });

  final String _title;
  final String _intro;
  final List<LegalSection> _sections;

  /// The document's own date; the site's legal date when null.
  final String? _lastUpdated;

  @override
  Widget build(BuildContext context) {
    final t = context.t.legal;

    return Scaffold(
      backgroundColor: Palette.navy1,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 30, 20, 60),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: _readingWidth),
                    child: Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        const Align(alignment: .centerLeft, child: MainLogo()),
                        const SizedBox(height: 34),
                        Text(
                          _title,
                          style: AppText.display.copyWith(fontSize: 31),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _lastUpdated ?? t.lastUpdated,
                          style: AppText.captionFaint,
                        ),
                        const SizedBox(height: 20),
                        const _DraftNotice(),
                        const SizedBox(height: 24),
                        Text(
                          _intro,
                          style: AppText.bodyDim.copyWith(height: 1.65),
                        ),
                        for (final section in _sections)
                          _Section(section: section),
                      ],
                    ),
                  ),
                ),
              ),
              // Full-bleed below the column, as on every reading page
              // (EG-839).
              const SiteFooter(),
            ],
          ),
        ),
      ),
    );
  }
}

/// The notice that this is not yet a reviewed, binding text — stated before
/// anybody reads the first clause, not buried at the end.
class _DraftNotice extends StatelessWidget {
  const _DraftNotice();

  @override
  Widget build(BuildContext context) {
    final t = context.t.legal;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Palette.yellowFill12,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            t.draftTitle,
            style: AppText.bodyBold.copyWith(color: Palette.yellow),
          ),
          const SizedBox(height: 6),
          Text(t.draftBody, style: AppText.bodyDim.copyWith(height: 1.55)),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this._section});

  final LegalSection _section;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 30),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Text(_section.heading, style: AppText.h2),
          for (final paragraph in _section.body)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                paragraph,
                style: AppText.body.copyWith(fontSize: 14.5, height: 1.65),
              ),
            ),
        ],
      ),
    );
  }
}
