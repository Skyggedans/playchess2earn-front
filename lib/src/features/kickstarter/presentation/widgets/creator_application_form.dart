import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/creator_application_validation.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';

/// One channel row as the form holds it while it is being filled in.
typedef _ChannelDraft = ({
  int id,
  CreatorPlatform platform,
  String url,
  String audience,
});

const _selectablePlatforms = [
  CreatorPlatform.youtube,
  CreatorPlatform.tiktok,
  CreatorPlatform.instagram,
  CreatorPlatform.x,
  CreatorPlatform.telegram,
  CreatorPlatform.twitch,
  CreatorPlatform.other,
];

/// The creator program's application (EG-875). It asks for nothing a payout
/// needs; the three agreements gate the button, and a hidden honeypot field
/// catches the bots that fill every input.
class CreatorApplicationForm extends HookConsumerWidget {
  const CreatorApplicationForm({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.creators;
    final formKey = useMemoized(GlobalKey<FormState>.new);
    final displayName = useTextEditingController();
    final nickname = useTextEditingController();
    final email = useTextEditingController();
    final country = useTextEditingController();
    final language = useTextEditingController();
    final comment = useTextEditingController();
    final honeypot = useTextEditingController();
    final nextId = useRef(1);

    final channels = useState<List<_ChannelDraft>>([
      (id: 0, platform: .youtube, url: '', audience: ''),
    ]);

    final hasAcceptedTerms = useState(false);
    final hasAcceptedData = useState(false);
    final hasPledgedDisclosure = useState(false);
    final isBusy = useState(false);
    final failure = useState<String?>(null);
    final sentTo = useState<String?>(null);
    final termsLink = useMemoized(TapGestureRecognizer.new);

    useEffect(() => termsLink.dispose, const []);

    termsLink.onTap = () =>
        unawaited(const CreatorTermsRoute().push<void>(context));

    String? message(CreatorFieldError? error) => switch (error) {
      null => null,
      .required => t.errors.required,
      .tooLong => t.errors.tooLong,
      .email => t.errors.email,
      .country => t.errors.country,
      .url => t.errors.url,
      .audience => t.errors.audience,
    };

    final entries = channels.value
        .map(
          (draft) => CreatorPlatformEntry(
            platform: draft.platform,
            url: draft.url.trim(),
            audience: int.tryParse(draft.audience.trim()),
          ),
        )
        .toList();

    final isReady = canSubmit(
      platforms: entries,
      hasAcceptedTerms: hasAcceptedTerms.value,
      hasAcceptedDataProcessing: hasAcceptedData.value,
      hasPledgedAdDisclosure: hasPledgedDisclosure.value,
    );

    Future<void> submit() async {
      if (!formKey.currentState!.validate()) return;

      isBusy.value = true;
      failure.value = null;

      try {
        await ref
            .read(applyAsCreatorUseCaseProvider)
            .call(
              CreatorApplication(
                displayName: displayName.text.trim(),
                nickname: nickname.text.trim(),
                email: email.text.trim(),
                country: country.text.trim().toUpperCase(),
                platforms: entries,
                contentLanguage: language.text.trim(),
                comment: comment.text.trim().isEmpty
                    ? null
                    : comment.text.trim(),
                hasAcceptedTerms: hasAcceptedTerms.value,
                hasAcceptedDataProcessing: hasAcceptedData.value,
                hasPledgedAdDisclosure: hasPledgedDisclosure.value,
                website: honeypot.text.isEmpty ? null : honeypot.text,
              ),
            );

        if (context.mounted) sentTo.value = email.text.trim();
      } on KickstarterException catch (e) {
        if (context.mounted) failure.value = e.message;
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    if (sentTo.value != null) {
      return _Sent(email: sentTo.value!);
    }

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 14,
            children: [
              Text(t.formTitle, style: AppText.h3),
              AuthTextField(
                label: t.fields.displayName,
                controller: displayName,
                validator: (v) =>
                    message(requiredText(v ?? '', maxLength: 120)),
              ),
              AuthTextField(
                key: E2eKeys.creatorNickname,
                label: t.fields.nickname,
                hint: t.fields.nicknameHint,
                controller: nickname,
                validator: (v) => message(requiredText(v ?? '', maxLength: 60)),
              ),
              AuthTextField(
                key: E2eKeys.creatorEmail,
                label: t.fields.email,
                controller: email,
                keyboardType: TextInputType.emailAddress,
                validator: (v) => message(emailError(v ?? '')),
              ),
              AuthTextField(
                label: t.fields.country,
                hint: t.fields.countryHint,
                controller: country,
                validator: (v) => message(countryError(v ?? '')),
              ),
              for (final draft in channels.value)
                _ChannelRow(
                  key: ValueKey(draft.id),
                  draft: draft,
                  canRemove: channels.value.length > 1,
                  urlError: (v) => message(urlError(v)),
                  audienceError: (v) => message(audienceError(v)),
                  onChanged: (updated) => channels.value = [
                    for (final row in channels.value)
                      row.id == updated.id ? updated : row,
                  ],
                  onRemove: () => channels.value = channels.value
                      .where((row) => row.id != draft.id)
                      .toList(),
                ),
              Align(
                alignment: .centerLeft,
                child: TextButton.icon(
                  onPressed: channels.value.length >= 8
                      ? null
                      : () => channels.value = [
                          ...channels.value,
                          (
                            id: nextId.value++,
                            platform: .tiktok,
                            url: '',
                            audience: '',
                          ),
                        ],
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(t.fields.addPlatform),
                ),
              ),
              AuthTextField(
                label: t.fields.language,
                controller: language,
                validator: (v) => message(requiredText(v ?? '', maxLength: 32)),
              ),
              AuthTextField(label: t.fields.comment, controller: comment),
              // The honeypot: never drawn, never focusable, never announced.
              Offstage(
                child: ExcludeSemantics(
                  child: TextField(
                    key: E2eKeys.creatorHoneypot,
                    controller: honeypot,
                    enableInteractiveSelection: false,
                  ),
                ),
              ),
              ConsentCheckbox.rich(
                key: E2eKeys.creatorAgreeTerms,
                richLabel: TextSpan(
                  text: t.agreeTermsPrefix,
                  children: [
                    TextSpan(
                      text: t.agreeTermsLink,
                      style: ConsentCheckbox.linkStyle,
                      recognizer: termsLink,
                    ),
                  ],
                ),
                isChecked: hasAcceptedTerms.value,
                onChanged: (v) => hasAcceptedTerms.value = v,
              ),
              ConsentCheckbox(
                key: E2eKeys.creatorAgreeData,
                label: t.agreeData,
                isChecked: hasAcceptedData.value,
                onChanged: (v) => hasAcceptedData.value = v,
              ),
              ConsentCheckbox(
                key: E2eKeys.creatorAgreeDisclosure,
                label: t.agreeDisclosure,
                isChecked: hasPledgedDisclosure.value,
                onChanged: (v) => hasPledgedDisclosure.value = v,
              ),
              if (failure.value != null)
                Text(
                  failure.value!,
                  style: AppText.caption.copyWith(color: Palette.red),
                ),
              GoldButton(
                key: E2eKeys.creatorSubmit,
                expand: true,
                isBusy: isBusy.value,
                onPressed: isReady && !isBusy.value ? submit : null,
                child: Text(t.submit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelRow extends HookWidget {
  const _ChannelRow({
    super.key,
    required this.draft,
    required this.canRemove,
    required this.urlError,
    required this.audienceError,
    required this.onChanged,
    required this.onRemove,
  });

  final _ChannelDraft draft;
  final bool canRemove;
  final String? Function(String) urlError;
  final String? Function(String) audienceError;
  final ValueChanged<_ChannelDraft> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.creators;
    final url = useTextEditingController(text: draft.url);
    final audience = useTextEditingController(text: draft.audience);

    String platformLabel(CreatorPlatform platform) => switch (platform) {
      .youtube => t.platforms.youtube,
      .tiktok => t.platforms.tiktok,
      .instagram => t.platforms.instagram,
      .x => t.platforms.x,
      .telegram => t.platforms.telegram,
      .twitch => t.platforms.twitch,
      .other || .unknown => t.platforms.other,
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: Palette.line),
        borderRadius: AppRadii.brSm,
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 10,
        children: [
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<CreatorPlatform>(
                  initialValue: draft.platform,
                  decoration: InputDecoration(labelText: t.fields.platform),
                  items: [
                    for (final platform in _selectablePlatforms)
                      DropdownMenuItem(
                        value: platform,
                        child: Text(platformLabel(platform)),
                      ),
                  ],
                  onChanged: (platform) {
                    if (platform != null) {
                      onChanged((
                        id: draft.id,
                        platform: platform,
                        url: url.text,
                        audience: audience.text,
                      ));
                    }
                  },
                ),
              ),
              if (canRemove)
                IconButton(
                  tooltip: t.fields.removePlatform,
                  onPressed: onRemove,
                  icon: const Icon(Icons.close, size: 18),
                ),
            ],
          ),
          AuthTextField(
            label: t.fields.url,
            controller: url,
            keyboardType: TextInputType.url,
            validator: (v) => urlError(v ?? ''),
            onChanged: (v) => onChanged((
              id: draft.id,
              platform: draft.platform,
              url: v,
              audience: audience.text,
            )),
          ),
          AuthTextField(
            label: t.fields.audience,
            controller: audience,
            keyboardType: TextInputType.number,
            validator: (v) => audienceError(v ?? ''),
            onChanged: (v) => onChanged((
              id: draft.id,
              platform: draft.platform,
              url: url.text,
              audience: v,
            )),
          ),
        ],
      ),
    );
  }
}

class _Sent extends StatelessWidget {
  const _Sent({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final t = context.t.kickstarter.creators;

    return SurfaceCard(
      key: E2eKeys.creatorSent,
      borderColor: Palette.green,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: .start,
          spacing: 8,
          children: [
            const Icon(Icons.mark_email_read_outlined, color: Palette.green),
            Text(t.sentTitle, style: AppText.h3),
            Text(t.sentBody(email: email), style: AppText.bodyDim),
          ],
        ),
      ),
    );
  }
}
