import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/content/application/blog_catalog.dart';
import 'package:playchess2earn/src/features/content/domain/blog_post.dart';
import 'package:playchess2earn/src/features/content/presentation/widgets/content_column.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';

/// One post (`/blog/{slug}`): its date, title and lede, then its sections.
///
/// A slug the blog does not carry is the app's not-found page, not an empty
/// post: a dead link should say it is dead.
class BlogPostPage extends StatelessWidget {
  const BlogPostPage({super.key, required this._slug});

  final String _slug;

  @override
  Widget build(BuildContext context) {
    final post = findBlogPost(_slug);

    if (post == null) return const NotFoundPage();

    return ContentColumn(
      children: [
        _Head(post: post),
        for (final section in post.sections) ...[
          const SizedBox(height: 26),
          _Section(section: section),
        ],
      ],
    );
  }
}

class _Head extends StatelessWidget {
  const _Head({required this._post});

  final BlogPost _post;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(
          context.t.content.blog.published(date: _post.publishedOn),
          style: AppText.captionFaint,
        ),
        const SizedBox(height: 10),
        Text(_post.title, style: AppText.display.copyWith(fontSize: 34)),
        const SizedBox(height: 14),
        Text(
          _post.summary,
          style: AppText.bodyDim.copyWith(fontSize: 15, height: 1.6),
        ),
        const SizedBox(height: 4),
        const Divider(height: 28, color: Palette.line),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this._section});

  final BlogSection _section;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(_section.heading, style: AppText.h3),
        for (final paragraph in _section.paragraphs) ...[
          const SizedBox(height: 10),
          Text(
            paragraph,
            style: AppText.body.copyWith(height: 1.7, color: Palette.inkDim),
          ),
        ],
      ],
    );
  }
}
