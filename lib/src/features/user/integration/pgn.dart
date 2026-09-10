// Exporting games as PGN, exposed for cross-feature composition.
// Consumer: game — the result card offers the finished board as a file, which
// is the same export the profile's history runs, for one id instead of a page.
export 'package:playchess2earn/src/features/user/application/profile_games_provider.dart'
    show GamesPgnExport, gamesPgnProvider, pgnExportLimit, pgnFilename;
