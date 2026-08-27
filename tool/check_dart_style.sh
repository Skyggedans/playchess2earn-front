#!/usr/bin/env bash
#
# Guard: staged .dart changes must follow .claude/skills/dart-style/SKILL.md.
#
# Sends the staged dart diff plus the rules to a local Ollama model through
# ~/.codex/tools/local_ai.py — the same script that backs the local-ollama-ai
# MCP server. The model answers with "VERDICT: PASS|FAIL" and a violation list;
# FAIL blocks the commit.
#
# Escape hatches:
#   SKIP_DART_STYLE=1     skip the check entirely
#   DART_STYLE_BLOCK=0    report violations but do not block the commit
#   OLLAMA_TIMEOUT_SECONDS      review read timeout (default 1800; see below)
#   DART_STYLE_WARMUP_TIMEOUT   model-load timeout (default 300)
#   OLLAMA_URL / OLLAMA_CODE_MODEL as usual
#
# Infrastructure failures (Ollama down, script missing) never block the commit.
#
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ "${SKIP_DART_STYLE:-0}" == "1" ]]; then
  echo "· dart-style check skipped (SKIP_DART_STYLE=1)."
  exit 0
fi

LOCAL_AI="${LOCAL_AI:-$HOME/.codex/tools/local_ai.py}"
RULES_FILE=".claude/skills/dart-style/SKILL.md"
# gemma4:31b catches spacing rules (1/4) that qwen3-coder:30b misses.
MODEL="${DART_STYLE_MODEL:-gemma4:31b}"
OLLAMA_URL="${OLLAMA_URL:-http://localhost:11434}"
REPORT=".local_ai/last_dart_style_check.md"

# local_ai.py reads OLLAMA_TIMEOUT_SECONDS once at import and hands it to httpx
# as the read timeout; its 300 s default was nowhere near enough, and the check
# had gone quietly toothless because of it. Past the timeout httpx aborts
# mid-generation, ask_ollama swallows the error into its RETURN VALUE (so the
# exit status stays 0), and the case below reports "inconclusive" and lets the
# commit through — every diff beyond a few hundred lines went unreviewed while
# still printing something reassuring.
#
# Measured 2026-08-27 on an RTX 4090, prompt = 16 KB of rules + the diff:
#     ~19 KB → ~120 s      ~29 KB → 527 s      ~43 KB → >900 s (still timed out)
# It is generation-bound at ~13 tok/s, because ollama sizes gemma4:31b's KV
# cache for a 32k context and only ~71% of the weights (15.4 of 21.8 GB) then
# fit in VRAM; the rest runs on the CPU at 11-23% GPU utilisation. num_ctx=8192
# does not rescue it — 21.8 GB will not fit in the ~19.7 GB free on this card at
# this quantization whatever the context.
#
# So the number below is a stopgap sized to the measurements, not a fix: a large
# commit still costs 15-30 min. The real answer is a smaller style model (the
# note above records why gemma4:31b was picked over qwen3-coder:30b, so that is
# a quality trade to make deliberately, not silently).
export OLLAMA_TIMEOUT_SECONDS="${OLLAMA_TIMEOUT_SECONDS:-1800}"

# Loading 21.8 GB of weights — partly to system RAM — is itself slower than the
# 120 s this once allowed, and a warm-up that times out is indistinguishable
# here from a server that is down: both skip the check.
WARMUP_TIMEOUT="${DART_STYLE_WARMUP_TIMEOUT:-300}"

if [[ ! -f "$LOCAL_AI" || ! -f "$RULES_FILE" ]]; then
  echo "· dart-style check skipped (local_ai.py or SKILL.md not found)." >&2
  exit 0
fi

diff="$(git diff --cached --unified=4 --diff-filter=ACMR -- '*.dart' \
  ':(exclude)*.g.dart' ':(exclude)*.freezed.dart' ':(exclude)*.auto_mappr.dart')"

# Pure renames / mode changes produce headers without hunks — nothing to review.
if [[ -z "$diff" ]] || ! grep -q '^@@' <<< "$diff"; then
  echo "✓ dart-style OK — no staged .dart content changes."
  exit 0
fi

# Fail fast (and never block) when Ollama is unreachable; keep the model warm
# for the actual review call.
if ! curl -s -o /dev/null --max-time "$WARMUP_TIMEOUT" "$OLLAMA_URL/api/chat" \
    -d "{\"model\":\"$MODEL\",\"messages\":[],\"stream\":false,\"keep_alive\":\"10m\"}"; then
  echo "· dart-style check skipped (Ollama unreachable at $OLLAMA_URL, or the" >&2
  echo "  model did not load within ${WARMUP_TIMEOUT}s)." >&2
  exit 0
fi

mkdir -p .local_ai
prompt_file="$(mktemp)"
trap 'rm -f "$prompt_file"' EXIT

{
  cat <<'EOF'
You are a strict Dart style checker running in a git pre-commit hook.

Below are the project's dart-style rules, then a staged git diff. Judge ONLY
the ADDED lines (starting with "+") of the .dart files in the diff; removed
and context lines are context only. Do not flag anything the rules do not
explicitly forbid, and honor the stated exceptions: the first-statement
exception in rules 1 and 4; rule 4 does NOT apply to argument-position
closures or widget-list items; for-in loops are allowed by rule 13. When you
are not certain a rule is violated, do NOT flag it.

Reply format — mandatory:
- The FIRST line of your reply must be exactly "VERDICT: PASS" or "VERDICT: FAIL".
- If FAIL, follow with one line per violation:
  <file>:<approx line> [rule N] <what is wrong> | fix: <short fix>
- Nothing else: no preamble, no markdown fences, no summary.

=== DART STYLE RULES ===
EOF
  cat "$RULES_FILE"
  cat <<'EOF'

=== STAGED DIFF ===
```diff
EOF
  printf '%s\n' "$diff"
  echo '```'
} > "$prompt_file"

echo "· dart-style: reviewing staged .dart diff with $MODEL..."

if ! output="$(python3 "$LOCAL_AI" ask --model "$MODEL" < "$prompt_file")"; then
  echo "· dart-style check skipped (local_ai.py failed)." >&2
  exit 0
fi

printf '%s\n' "$output" > "$REPORT"

verdict="$(printf '%s\n' "$output" | grep -m1 -oE 'VERDICT: (PASS|FAIL)' || true)"

case "$verdict" in
  "VERDICT: PASS")
    echo "✓ dart-style OK — staged .dart changes follow the skill rules."
    ;;
  "VERDICT: FAIL")
    echo "✗ dart-style violations in staged .dart changes:"
    printf '%s\n' "$output" | grep -v '^VERDICT:' | sed 's/^/    /'
    echo "  Full report: $REPORT   (bypass once: SKIP_DART_STYLE=1 git commit ...)"

    if [[ "${DART_STYLE_BLOCK:-1}" == "1" ]]; then
      exit 1
    fi
    echo "· not blocking (DART_STYLE_BLOCK=0)."
    ;;
  *)
    # Model answered without the protocol (or Ollama returned an error string);
    # treat as an infrastructure failure, not a verdict.
    echo "· dart-style check inconclusive (no VERDICT line); see $REPORT." >&2
    ;;
esac
