#!/usr/bin/env bash
# Generate a colored dependency graph by Clean Architecture layer.
#
# Usage:
#   tool/deps_graph.sh                              # full project -> deps.svg
#   tool/deps_graph.sh lib/src/features/game        # one feature
#   tool/deps_graph.sh lib/src/features/game game.svg
#
# Env:
#   LAYOUT=sfdp|dot|fdp|neato|circo   (default: sfdp)

set -euo pipefail

TARGET="${1:-lib/}"
OUTPUT="${2:-deps.svg}"
LAYOUT="${LAYOUT:-sfdp}"

LAKOS="$(command -v lakos || true)"
[[ -z "$LAKOS" && -x "$HOME/.pub-cache/bin/lakos" ]] && LAKOS="$HOME/.pub-cache/bin/lakos"
[[ -z "$LAKOS" ]] && { echo "lakos not found. Run: dart pub global activate lakos"; exit 1; }
command -v "$LAYOUT" >/dev/null || { echo "$LAYOUT not found. Install graphviz."; exit 1; }

TMP=$(mktemp -d)
trap "rm -rf $TMP" EXIT

# 1. Generate base DOT (ignore generated files).
# Lakos only honors one --ignore; combine patterns with brace expansion.
# --cycles-allowed: don't exit non-zero on dependency cycles (default is to fail).
"$LAKOS" "$TARGET" \
  --cycles-allowed \
  -i '{**/*.g.dart,**/*.freezed.dart,**/*.gr.dart,**/*.auto_mappr.dart}' \
  > "$TMP/raw.dot"

# 2. Inject fillcolor on node lines based on layer in path.
awk '
  /\];[[:space:]]*$/ {
    if      ($0 ~ /\/domain\//)       sub(/\];[[:space:]]*$/, ", fillcolor=\"#a8d8ea\", style=filled];")
    else if ($0 ~ /\/application\//)  sub(/\];[[:space:]]*$/, ", fillcolor=\"#aa96da\", style=filled];")
    else if ($0 ~ /\/data\//)         sub(/\];[[:space:]]*$/, ", fillcolor=\"#fcbad3\", style=filled];")
    else if ($0 ~ /\/integration\//)  sub(/\];[[:space:]]*$/, ", fillcolor=\"#c9a0dc\", style=filled];")
    else if ($0 ~ /\/infrastructure\//) sub(/\];[[:space:]]*$/, ", fillcolor=\"#ffd6a5\", style=filled];")
    else if ($0 ~ /\/presentation\//) sub(/\];[[:space:]]*$/, ", fillcolor=\"#ffffd2\", style=filled];")
    else if ($0 ~ /\/core\//)         sub(/\];[[:space:]]*$/, ", fillcolor=\"#d3d3d3\", style=filled];")
    else if ($0 ~ /\/shared\//)       sub(/\];[[:space:]]*$/, ", fillcolor=\"#b8e0d2\", style=filled];")
    else if ($0 ~ /\/app\//)          sub(/\];[[:space:]]*$/, ", fillcolor=\"#f4a896\", style=filled];")
  }
  { print }
' "$TMP/raw.dot" > "$TMP/colored.dot"

# 3. Strip final closing brace, append legend + brace.
LEGEND='
  subgraph cluster_legend {
    label = "Clean Architecture layers";
    labelloc = "t";
    fontsize = 16;
    style = "rounded,filled";
    fillcolor = "white";
    color = "gray70";
    node [shape=box, style=filled, fontsize=12, width=1.6];
    l_domain       [label="domain",       fillcolor="#a8d8ea"];
    l_application  [label="application",  fillcolor="#aa96da"];
    l_data         [label="data",         fillcolor="#fcbad3"];
    l_integration  [label="integration",  fillcolor="#c9a0dc"];
    l_infrastructure [label="infrastructure", fillcolor="#ffd6a5"];
    l_presentation [label="presentation", fillcolor="#ffffd2"];
    l_core         [label="core",         fillcolor="#d3d3d3"];
    l_shared       [label="shared",       fillcolor="#b8e0d2"];
    l_app          [label="app",          fillcolor="#f4a896"];
    l_domain -> l_application -> l_data -> l_integration -> l_infrastructure -> l_presentation -> l_core -> l_shared -> l_app [style=invis];
  }
'

# Insert legend BEFORE the final digraph closing brace.
# Subgraph closers are indented; only the digraph closer is at column 0.
awk -v legend="$LEGEND" '
  /^}$/ && !done { print legend; done=1 }
  { print }
' "$TMP/colored.dot" > "$TMP/final.dot"

# 4. Render.
"$LAYOUT" -Tsvg \
  -Goverlap=prism \
  -Gsplines=true \
  -Gpack=true \
  -Gpackmode="clust" \
  -Gbgcolor="#fafafa" \
  -Nfontname="Inter,Helvetica,Arial,sans-serif" \
  -Efontname="Inter,Helvetica,Arial,sans-serif" \
  "$TMP/final.dot" -o "$OUTPUT"

# Also keep the DOT file alongside the SVG for inspection.
cp "$TMP/final.dot" "${OUTPUT%.svg}.dot"

echo "Generated:"
echo "  $OUTPUT"
echo "  ${OUTPUT%.svg}.dot"
echo ""
echo "Tip: try LAYOUT=fdp tool/deps_graph.sh ... for a denser layout."
