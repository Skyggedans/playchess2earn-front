flutter clean
flutter pub get
dart run tool/gen_config.dart dev
dart run slang
dart run build_runner build --delete-conflicting-outputs
