import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/legal/presentation/widgets/legal_document.dart';

/// The Privacy Policy (`/privacy`), linked from the same places as the terms.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.legal.privacy;

    return LegalDocument(title: t.title, intro: t.intro, sections: t.sections);
  }
}
