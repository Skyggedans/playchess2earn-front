import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/legal/presentation/widgets/legal_document.dart';

/// The Kickstarter creator program's terms (`/kickstarter/creators/terms`,
/// EG-875), linked from the program's sign-up form. A draft: the facts only
/// the owner knows read as `[TBD]` until they are filled in.
class CreatorTermsPage extends StatelessWidget {
  const CreatorTermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.legal.creatorTerms;

    return LegalDocument(
      title: t.title,
      intro: t.intro,
      sections: t.sections,
      lastUpdated: t.lastUpdated,
    );
  }
}
