#!/usr/bin/env bash
#
# Guard: feature presentation/ is private.
#
# Nothing outside features/<X> — другие фичи, app/ (router, bootstrap), core/ —
# may import features/<X>/presentation/ directly. Public widgets, pages,
# dialogs, controllers and extensions are exposed only through the feature's
# integration/ barrels (widgets.dart, pages.dart, controllers.dart,
# extensions.dart), and consumers import those. The domain/application/data
# layers are not gated — only presentation/.
#
# NOTE: this is the dependency-free stopgap. The preferred enforcement is an
# in-IDE custom_lint rule, currently BLOCKED — custom_lint pins analyzer ^8
# while riverpod_generator/retrofit_generator require analyzer ^9. Re-enable
# custom_lint (see commented dev_dep in pubspec.yaml) once it supports
# analyzer 9, then keep this script as a CI backstop or drop it.
#
set -euo pipefail
cd "$(dirname "$0")/.."

violations=0

# grep returns 1 when nothing matches; tolerate it under `set -e`.
matches="$(grep -rn \
  "import 'package:playchess2earn/src/features/[a-z0-9_]*/presentation/" \
  --include='*.dart' lib || true)"

while IFS= read -r entry; do
  [ -z "$entry" ] && continue

  file="${entry%%:*}"
  content="${entry#*:}"
  content="${content#*:}"

  importer="$(printf '%s' "$file" | sed -n 's|.*/features/\([a-z0-9_]*\)/.*|\1|p')"
  target="$(printf '%s' "$content" | sed -n 's|.*features/\([a-z0-9_]*\)/presentation/.*|\1|p')"

  # Only same-feature imports may touch presentation/ (app/, core/ have no
  # feature of their own and must go through integration/ like everyone else).
  if [ -z "$target" ] || [ "$target" = "$importer" ]; then
    continue
  fi

  echo "✗ [${importer:-app/core}] → [$target]/presentation   $file"
  echo "    ${content#"${content%%[![:space:]]*}"}"
  violations=$((violations + 1))
done <<< "$matches"

if [ "$violations" -gt 0 ]; then
  echo
  echo "✗ $violations cross-feature presentation import(s) bypassing integration/."
  echo "  Expose the widget/extension via the target feature's integration/ barrel"
  echo "  (integration/widgets.dart | integration/extensions.dart) and import that."
  exit 1
fi

echo "✓ feature boundaries OK — no cross-feature presentation imports."
