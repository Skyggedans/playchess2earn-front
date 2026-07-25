import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "Straight answers before you stake." A single-open accordion; the first item
/// is open by default.
class FaqBlock extends HookWidget {
  const FaqBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.faq;
    final open = useState<int>(0);

    final questions = t.questions;
    final answers = t.answers;

    return LandingSection(
      child: Column(
        children: [
          SectionHead(
            eyebrow: t.eyebrow,
            title: [TextSpan(text: t.title)],
            centered: true,
          ),
          const SizedBox(height: 40),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              children: [
                for (final (index, question) in questions.indexed)
                  _FaqItem(
                    question: question,
                    answer: answers[index],
                    isOpen: open.value == index,
                    onTap: () => open.value = open.value == index ? -1 : index,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqItem extends StatelessWidget {
  const _FaqItem({
    required this._question,
    required this._answer,
    required this._isOpen,
    required this._onTap,
  });

  final String _question;
  final String _answer;
  final bool _isOpen;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: _isOpen ? Palette.lineStrong : Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          GestureDetector(
            onTap: _onTap,
            behavior: .opaque,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _question,
                      style: AppText.h3.copyWith(fontSize: 20),
                    ),
                  ),
                  const SizedBox(width: 16),
                  AnimatedRotation(
                    turns: _isOpen ? .125 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: const Icon(
                      Icons.add,
                      size: 22,
                      color: Palette.yellow,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            alignment: Alignment.topCenter,
            curve: Curves.easeInOut,
            child: _isOpen
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: Text(
                      _answer,
                      style: AppText.bodyDim.copyWith(height: 1.7),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
