import 'package:freezed_annotation/freezed_annotation.dart';

part 'blog_post.freezed.dart';

/// One post of the bundled blog.
///
/// The blog has no CMS: every post ships inside the app, so a post is plain
/// data and a new one is a commit.
@freezed
abstract class BlogPost with _$BlogPost {
  const factory BlogPost({
    /// The last segment of `/blog/{slug}` — stable once published, because a
    /// shared link must keep working.
    required String slug,

    /// The publication day, `YYYY-MM-DD`, shown as written.
    required String publishedOn,
    required String title,

    /// One or two sentences for the list and the page's lede.
    required String summary,
    required List<BlogSection> sections,
  }) = _BlogPost;
}

/// A headed run of paragraphs inside a [BlogPost].
@freezed
abstract class BlogSection with _$BlogSection {
  const factory BlogSection({
    required String heading,
    required List<String> paragraphs,
  }) = _BlogSection;
}
