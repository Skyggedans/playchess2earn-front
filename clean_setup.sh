#!/usr/bin/env bash
# One-shot setup of a fresh clone: submodule, dependencies, generated code and
# the pre-commit hook. Safe to re-run.
set -euo pipefail
cd "$(dirname "$0")"

# packages/dartchess is a submodule AND a path dependency_override, so without
# it `flutter pub get` has nothing to resolve `dartchess` to. First, always.
git submodule update --init --recursive

flutter clean
flutter pub get

# core.hooksPath is local config and is never cloned: this line is the only
# thing that installs the pre-commit hook.
git config core.hooksPath .githooks

dart run tool/gen_config.dart dev
dart run slang
dart run build_runner build --delete-conflicting-outputs

# gen_config regenerates the TRACKED lib/app_config.dart through dart_define in
# the generator's own formatting, while the committed copy has been through
# `dart format`. The file's shape comes from pubspec.yaml rather than from the
# flavour, so nothing is lost by restoring it — and leaving it dirty would fail
# the format hook on the very first commit.
git checkout -- lib/app_config.dart

echo
echo "Setup done. Next:"
echo "  flutter test"
echo "  dart format --output=none --set-exit-if-changed lib test tool packages/pc2e_responsive packages/pc2e_ui_kit"
echo
echo "Working with a coding agent here? The harness this repository is written"
echo "for — skills, plugins, MCP servers — installs separately, because none of"
echo "it belongs in a build:"
echo "  bash tool/setup_agent.sh          # install what is missing"
echo "  bash tool/setup_agent.sh --check  # report only"
