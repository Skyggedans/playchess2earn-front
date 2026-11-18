import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/content/application/blog_catalog.dart';
import 'package:playchess2earn/src/features/content/domain/blog_post.dart';
import 'package:playchess2earn/src/features/content/presentation/widgets/content_column.dart';

/// The blog (`/blog`): every bundled post, newest first, each a card that opens
/// the post.
class BlogPage extends StatelessWidget {
  const BlogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.content.blog;

    return ContentColumn(
      children: [
        ContentMasthead(
          icon: Icons.article_outlined,
          title: t.title,
          lede: t.lede,
        ),
        const SizedBox(height: 24),
        for (final post in blogPosts) ...[
          _PostCard(post: post),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _PostCard extends StatelessWidget {
  const _PostCard({required this._post});

  final BlogPost _post;

  @override
  Widget build(BuildContext context) {
    final t = context.t.content.blog;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => BlogPostRoute(_post.slug).go(context),
        behavior: .opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: Palette.navy2,
            borderRadius: AppRadii.brLg,
            border: Border.all(color: Palette.line),
          ),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Text(
                t.published(date: _post.publishedOn),
                style: AppText.captionFaint,
              ),
              const SizedBox(height: 6),
              Text(_post.title, style: AppText.h3.copyWith(fontSize: 19)),
              const SizedBox(height: 8),
              ContentParagraph(_post.summary),
              const SizedBox(height: 12),
              Text(
                t.read,
                style: AppText.captionStrong.copyWith(color: Palette.yellow),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
