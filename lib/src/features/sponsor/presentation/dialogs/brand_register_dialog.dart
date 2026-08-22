import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';

/// Registers a brand. Returns its slug, or null if the dialog was dismissed.
Future<String?> showBrandRegisterDialog(BuildContext context) =>
    showDialog<String>(
      context: context,
      builder: (_) => const _BrandRegisterDialog(),
    );

/// The industries a brand can pick, and what each one costs it.
///
/// Mirrors the backend's `SponsorCategory`. The three that need a human are
/// marked, and the two we do not carry are simply not offered — refusing at
/// submit time after somebody filled in a form is a worse answer than not
/// offering the option.
const _categories = <String, String>{
  'AVIATION_TRAVEL': 'Aviation · travel',
  'TECH': 'Tech',
  'RETAIL': 'Retail',
  'FINANCE': 'Finance',
  'EDUCATION': 'Education',
  'MEDIA': 'Media',
  'GAMING': 'Gaming',
  'SPORTS': 'Sports',
  'FOOD_DRINK': 'Food · drink',
  'OTHER': 'Other',
  'BETTING': 'Betting',
  'ALCOHOL': 'Alcohol',
};

const _needsReview = {'BETTING', 'ALCOHOL'};

class _BrandRegisterDialog extends HookConsumerWidget {
  const _BrandRegisterDialog();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.register;
    final name = useTextEditingController();
    final legalName = useTextEditingController();
    final website = useTextEditingController();
    final headquarters = useTextEditingController();
    final category = useState('OTHER');
    final isBusy = useState(false);
    final error = useState<String?>(null);

    Future<void> submit() async {
      if (isBusy.value || name.text.trim().isEmpty) return;

      isBusy.value = true;
      error.value = null;

      try {
        final brand = await ref.read(registerBrandUseCaseProvider)(
          name: name.text.trim(),
          category: category.value,
          legalName: legalName.text.trim().isEmpty
              ? null
              : legalName.text.trim(),
          website: website.text.trim().isEmpty ? null : website.text.trim(),
          headquarters: headquarters.text.trim().isEmpty
              ? null
              : headquarters.text.trim(),
        );

        if (context.mounted) Navigator.of(context).pop(brand.slug);
      } catch (_) {
        error.value = t.failed;
      } finally {
        isBusy.value = false;
      }
    }

    final message = error.value;

    return AlertDialog(
      title: Text(t.title),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: t.name),
              ),
              const SizedBox(height: 4),
              Text(t.nameHint, style: AppText.captionFaint),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                initialValue: category.value,
                decoration: InputDecoration(labelText: t.category),
                items: [
                  for (final entry in _categories.entries)
                    DropdownMenuItem(
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                ],
                onChanged: (value) => category.value = value ?? 'OTHER',
              ),
              if (_needsReview.contains(category.value)) ...[
                const SizedBox(height: 6),
                Text(
                  t.restrictedHint,
                  style: AppText.captionFaint.copyWith(color: Palette.caution),
                ),
              ],
              const SizedBox(height: 14),
              TextField(
                controller: legalName,
                decoration: InputDecoration(labelText: t.legalName),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: website,
                decoration: InputDecoration(labelText: t.website),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: headquarters,
                decoration: InputDecoration(labelText: t.headquarters),
              ),
              if (message != null) ...[
                const SizedBox(height: 12),
                Text(
                  message,
                  style: AppText.caption.copyWith(color: Palette.red),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        GhostButton(
          // The dialog lands on the root navigator, so this pops the builder's
          // context — popping the page's would take the page with it.
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        GoldButton(
          onPressed: isBusy.value ? null : submit,
          child: Text(t.submit),
        ),
      ],
    );
  }
}
