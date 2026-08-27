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
# Benchmarked 2026-08-27 on one fixture carrying eight deliberate violations
# (rules 1, 2, 4, 5, 7, 10, 11, 13) plus a deliberately clean method, and on a
# real 29 KB diff:
#
#   gemma4:31b       8/8 found, 318 s — but 3 FALSE positives on the real diff
#   qwen3.8:27b      7/8 found, 124 s — no false positives (misses rule 4)
#   qwen3-coder:30b  0/8 found,   8 s — and argues the C-style loop is fine
#
# qwen3.8:27b for one missed blank line: it is ~3x faster per token, it does not
# invent violations, and the advisory review after this one already loads it —
# with 19.9 GB of gemma4 and 17.7 GB of qwen3.8 unable to share 24 GB of VRAM,
# sharing a model saves a full unload/reload per commit. qwen3-coder:30b is the
# fastest and completely blind; do not be tempted.
MODEL="${DART_STYLE_MODEL:-qwen3.8:27b}"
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
# Measured 2026-08-27 on an RTX 4090, prompt = 16 KB of rules + the diff. With
# the old gemma4:31b: ~19 KB → ~120 s, ~29 KB → 527 s, ~43 KB → over 900 s. It
# is generation-bound, and no model here is fully GPU-resident: ollama sizes the
# KV cache for a 32k context, leaving gemma4 at 71% and qwen3.8 at 77% in VRAM
# with the rest on the CPU. num_ctx=8192 does not rescue that — the weights
# alone do not fit in the ~19.7 GB free on this card at this quantization.
#
# The model swap above cuts the 29 KB case to 160 s, so the ceiling below is now
# generous rather than tight. It stays high anyway: it is a ceiling, not a cost,
# and the failure it guards against is silent.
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
classify_file="$(mktemp)"
trap 'rm -f "$prompt_file" "$classify_file"' EXIT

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

# The one-line protocol is only honoured when there is nothing to report. Faced
# with real violations, all three models benchmarked here answered with a
# markdown review instead — so the missing-verdict path was being taken in
# exactly the case this check exists for, and it used to end in a shrug that let
# the commit through. When the protocol is missing, ask a second, cheap question
# about the review that did come back.
if [[ -z "$verdict" ]]; then
  if grep -qE '^Ollama (request failed|error)' <<< "$output"; then
    echo "· dart-style check skipped (the Ollama call failed:" >&2
    echo "  $(head -1 <<< "$output"))." >&2
    exit 0
  fi

  echo "· dart-style: reply ignored the protocol — asking $MODEL to read it back..."

  {
    cat <<'EOF'
Below is a Dart style review of a git diff. Report what it concluded.

Answer with exactly one word and nothing else:
PASS  — the review reports no violations
FAIL  — the review reports one or more violations

=== REVIEW ===
EOF
    printf '%s\n' "$output"
  } > "$classify_file"

  readback="$(python3 "$LOCAL_AI" ask --model "$MODEL" < "$classify_file" || true)"

  case "$(printf '%s' "$readback" | grep -m1 -oE '\b(PASS|FAIL)\b' || true)" in
    PASS) verdict="VERDICT: PASS" ;;
    FAIL) verdict="VERDICT: FAIL" ;;
  esac
fi

case "$verdict" in
  "VERDICT: PASS")
    echo "✓ dart-style OK — staged .dart changes follow the skill rules."
    ;;
  "VERDICT: FAIL")
    echo "✗ dart-style violations in staged .dart changes:"
    printf '%s\n' "$output" | grep -v '^VERDICT:' | sed 's/^/    /' | head -40
    echo "  Full report: $REPORT   (bypass once: SKIP_DART_STYLE=1 git commit ...)"

    if [[ "${DART_STYLE_BLOCK:-1}" == "1" ]]; then
      exit 1
    fi
    echo "· not blocking (DART_STYLE_BLOCK=0)."
    ;;
  *)
    # Neither the review nor the read-back produced a verdict. Ollama failing is
    # handled above and exits 0; reaching here means a review came back and
    # could not be read. Waving that through is what made this check decorative
    # — an unread review is not a passed one.
    echo "✗ dart-style could not be read: no verdict from the review, and the"
    echo "  read-back did not answer PASS or FAIL either."
    echo "  Full report: $REPORT   (bypass once: SKIP_DART_STYLE=1 git commit ...)"

    if [[ "${DART_STYLE_BLOCK:-1}" == "1" ]]; then
      exit 1
    fi
    echo "· not blocking (DART_STYLE_BLOCK=0)."
    ;;
esac
