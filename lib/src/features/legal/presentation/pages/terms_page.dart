import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/legal/presentation/widgets/legal_document.dart';

/// The Terms of Service (`/terms`), linked from both footers, the auth pages'
/// footnote and the sign-up consent line.
class TermsPage extends StatelessWidget {
  const TermsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.legal.terms;

    return LegalDocument(title: t.title, intro: t.intro, sections: t.sections);
  }
}
