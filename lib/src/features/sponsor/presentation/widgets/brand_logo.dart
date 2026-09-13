import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// A brand's logo, or its initial when it has not uploaded one.
///
/// The fallback is a letter rather than a placeholder graphic: a brand page is
/// live from the moment it is verified, and an empty grey box in the hero reads
/// as broken where an initial reads as "not uploaded yet".
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    required this.name,
    this.logoUrl,
    this.accent,
    this.size = 96,
  });

  final String name;
  final String? logoUrl;
  final String? accent;
  final double size;

  @override
  Widget build(BuildContext context) {
    final url = logoUrl;
    final tone = accentOf(accent);

    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.19),
      child: SizedBox.square(
        dimension: size,
        child: url == null || url.isEmpty
            ? _Initial(name: name, size: size, tone: tone)
            : Image.network(
                url,
                fit: .cover,
                errorBuilder: (_, _, _) =>
                    _Initial(name: name, size: size, tone: tone),
              ),
      ),
    );
  }
}

/// Opaque on purpose: the hero paints the accent behind the logo, but a
/// directory row or a preview tile does not, and a light accent's navy
/// initial would vanish on navy.
class _Initial extends StatelessWidget {
  const _Initial({required this.name, required this.size, required this.tone});

  final String name;
  final double size;
  final Color tone;

  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return ColoredBox(
      color: Color.alphaBlend(onAccent(tone).withValues(alpha: 0.10), tone),
      child: Center(
        child: Text(
          letter,
          style: AppText.h3.copyWith(
            fontSize: size * 0.42,
            color: onAccent(tone),
          ),
        ),
      ),
    );
  }
}
