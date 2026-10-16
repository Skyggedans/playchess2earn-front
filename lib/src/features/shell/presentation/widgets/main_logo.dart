import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/brand_pawn.dart';

class MainLogo extends ConsumerWidget {
  const MainLogo({super.key, this.hasWordmark = true});

  /// The mark stays at every width; only the word beside it gives way, as in
  /// the mockup. Told rather than measured: the app-bar title slot sizes
  /// itself to this widget, so it has no room of its own to read.
  final bool hasWordmark;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final title = context.t.common.appTitle;
    final accentIndex = title.indexOf('2');

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => router.go('/'),
        child: Row(
          mainAxisSize: .min,
          crossAxisAlignment: .baseline,
          textBaseline: .alphabetic,
          spacing: 10,
          children: [
            const Baseline(
              baseline: BrandPawn.defaultSize,
              baselineType: .alphabetic,
              child: BrandPawn(),
            ),
            if (hasWordmark)
              // Shrinks rather than overflows: in a face wider than the
              // designed one (Google Fonts not loaded) the word would
              // otherwise run past a narrow slot such as the wizard's rail.
              Flexible(
                child: FittedBox(
                  fit: .scaleDown,
                  alignment: .centerLeft,
                  child: Text.rich(
                    accentIndex < 0
                        ? TextSpan(text: title)
                        : TextSpan(
                            children: [
                              TextSpan(text: title.substring(0, accentIndex)),
                              TextSpan(
                                text: title[accentIndex],
                                style: const TextStyle(color: Palette.yellow),
                              ),
                              TextSpan(text: title.substring(accentIndex + 1)),
                            ],
                          ),
                    style: AppText.brand,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
