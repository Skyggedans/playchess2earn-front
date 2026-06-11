flutter clean
flutter pub get
git config core.hooksPath .githooks
dart run tool/gen_config.dart dev
dart run slang
dart run build_runner build --delete-conflicting-outputs
