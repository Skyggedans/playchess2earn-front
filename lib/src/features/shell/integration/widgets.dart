// Public shell widgets exposed for cross-feature composition.
// Consumer: the app router (every route renders inside MainScaffold); the auth
// pages reuse the wordmark [MainLogo] in their full-bleed pane; the onboarding
// wizard draws its own gold wordmark around the shared [BrandMark].
export 'package:playchess2earn/src/features/shell/presentation/widgets/brand_mark.dart';
export 'package:playchess2earn/src/features/shell/presentation/widgets/main_logo.dart';
export 'package:playchess2earn/src/features/shell/presentation/widgets/main_scaffold.dart';
