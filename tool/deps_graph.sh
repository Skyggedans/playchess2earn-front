#!/usr/bin/env bash
# Generate a colored Clean-Architecture dependency graph, focused on a target.
#
# The whole project (ROOT) is scanned, then filtered to a cone around TARGET:
#   - downstream: libraries TARGET depends on, transitively  (what it needs)
#   - upstream:   libraries that depend on TARGET, transitively  (who needs it)
# TARGET's own libraries get a thick orange border. Cross-dir edges are kept,
# so e.g. features/create_game -> core/... shows up (plain lakos can't do this).
#
# Usage:
#   tool/deps_graph.sh                                       # whole project
#   tool/deps_graph.sh lib/src/features/create_game          # down + up
#   tool/deps_graph.sh --no-up lib/src/features/game g.svg   # downstream only
#   tool/deps_graph.sh --no-up --depth 1 lib/src/features/x  # direct deps only
#
# Flags:
#   --no-up      exclude upstream (who depends on TARGET) — downstream only
#   --up-only    exclude downstream — upstream only
#   --self       only TARGET's own files — no dependency cone at all
#   --depth N    limit the cone to N hops from TARGET (0 = unlimited, default)
#   (default: both directions, unlimited depth)
#
# Env:
#   ROOT=lib                          tree scanned by lakos (TARGET lives under it)
#   LAYOUT=sfdp|dot|fdp|neato|circo   (default: sfdp)

set -euo pipefail

WANT_DOWN=1
WANT_UP=1
DEPTH=0          # 0 = unlimited; N = at most N hops from TARGET
POS=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-up | --down-only) WANT_UP=0 ;;
    --up-only)             WANT_DOWN=0 ;;
    --self)                WANT_UP=0; WANT_DOWN=0 ;;
    --depth)               DEPTH="${2:?--depth needs a number}"; shift ;;
    --depth=*)             DEPTH="${1#*=}" ;;
    -h | --help)           sed -n '2,26p' "$0"; exit 0 ;;
    --)                    shift; while [[ $# -gt 0 ]]; do POS+=("$1"); shift; done; break ;;
    -*)                    echo "unknown flag: $1" >&2; exit 2 ;;
    *)                     POS+=("$1") ;;
  esac
  shift
done

[[ "$DEPTH" =~ ^[0-9]+$ ]] || { echo "error: --depth must be a non-negative integer." >&2; exit 2; }

ROOT="${ROOT:-lib}"
TARGET="${POS[0]:-$ROOT}"
OUTPUT="${POS[1]:-deps.svg}"
LAYOUT="${LAYOUT:-sfdp}"

# TARGET must live under ROOT (node ids are ROOT-relative). This also catches
# the common slip of passing the output path as the only positional arg.
case "$TARGET" in
  "$ROOT" | "$ROOT"/*) : ;;
  *)
    echo "error: TARGET '$TARGET' is not under ROOT '$ROOT'." >&2
    echo "usage: tool/deps_graph.sh [--no-up|--up-only] <dir-under-$ROOT> [out.svg]" >&2
    exit 2
    ;;
esac

# Node ids are ROOT-relative ('/src/...'); '' = whole project.
FOCUS="${TARGET#"$ROOT"}"
FOCUS="${FOCUS%/}"

# Direction flags (--no-up/--up-only/--self) do nothing without a real sub-focus
# (for the whole project the cone — or "self" — is the whole project). Warn
# instead of silently no-op'ing.
if [[ -z "$FOCUS" && ( "$WANT_UP" == 0 || "$WANT_DOWN" == 0 ) ]]; then
  echo "warning: --no-up/--up-only/--self need a TARGET under $ROOT; with the" \
       "whole project they have no effect." >&2
fi

LAKOS="$(command -v lakos || true)"
[[ -z "$LAKOS" && -x "$HOME/.pub-cache/bin/lakos" ]] && LAKOS="$HOME/.pub-cache/bin/lakos"
[[ -z "$LAKOS" ]] && { echo "lakos not found. Run: dart pub global activate lakos"; exit 1; }
command -v "$LAYOUT" >/dev/null || { echo "$LAYOUT not found. Install graphviz."; exit 1; }
command -v python3 >/dev/null || { echo "python3 not found."; exit 1; }

TMP=$(mktemp -d)
trap "rm -rf $TMP" EXIT

# 1. Scan the WHOLE ROOT (the full cross-dir graph is needed to walk the cone).
# Lakos only honors one --ignore; combine patterns with brace expansion.
# --cycles-allowed: don't exit non-zero on dependency cycles (default is to fail).
"$LAKOS" "$ROOT" \
  --no-tree \
  --cycles-allowed \
  -i '{**/*.g.dart,**/*.freezed.dart,**/*.gr.dart,**/*.auto_mappr.dart}' \
  > "$TMP/full.dot"

# 1b. Filter to the cone around TARGET (FOCUS computed above).
FOCUS="$FOCUS" WANT_DOWN="$WANT_DOWN" WANT_UP="$WANT_UP" DEPTH="$DEPTH" \
  python3 "$(dirname "$0")/deps_cone.py" "$TMP/full.dot" "$TMP/raw.dot"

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
