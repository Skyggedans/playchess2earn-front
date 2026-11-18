import 'package:collection/collection.dart';
import 'package:playchess2earn/src/features/content/data/bundled_blog_posts.dart';
import 'package:playchess2earn/src/features/content/domain/blog_post.dart';

/// The posts the blog lists, newest first.
///
/// A plain getter rather than a provider: the posts are bundled constants, so
/// there is no loading, no failure and nothing to invalidate.
List<BlogPost> get blogPosts => bundledBlogPosts;

/// The post published at `/blog/{slug}`, or null when there is none.
BlogPost? findBlogPost(String slug) =>
    bundledBlogPosts.firstWhereOrNull((post) => post.slug == slug);
