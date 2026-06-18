#!/usr/bin/env bash
# progress-bot — print-mode Telegram bridge.
# We poll Telegram ourselves and run `claude -p` per message, then send the
# answer back via the Bot API. No --channels / telegram plugin (its headless
# inbound injection doesn't fire), so this poller is the only getUpdates consumer.
set -euo pipefail

export HOME=/root

# One-time auth helper:  docker compose run --rm -it bot auth
# Prints a subscription OAuth token to paste into .env as CLAUDE_CODE_OAUTH_TOKEN.
if [ "${1:-}" = "auth" ]; then
  exec claude setup-token
fi

: "${TELEGRAM_BOT_TOKEN:?set TELEGRAM_BOT_TOKEN}"
: "${GITHUB_TOKEN:?set GITHUB_TOKEN}"
: "${TELEGRAM_ALLOW_FROM:?set TELEGRAM_ALLOW_FROM (your numeric Telegram user id)}"
if [ -z "${CLAUDE_CODE_OAUTH_TOKEN:-}" ] && [ -z "${ANTHROPIC_API_KEY:-}" ]; then
  echo "[bot] NOT AUTHENTICATED — set CLAUDE_CODE_OAUTH_TOKEN in .env"
  echo "[bot] (generate it once with:  docker compose run --rm -it bot auth )"
  echo "[bot] sleeping 60s to avoid a restart loop…"
  sleep 60
  exit 1
fi

REPOS=/state/repos
FRONT="$REPOS/front"
BACK="$REPOS/back"
export PC2E_BACKEND_DIR="$BACK"
export DISABLE_AUTOUPDATER=1
# UTF-8 locale so bash ${var:0:N} counts CHARACTERS (Telegram rejects chunks cut
# mid-multibyte-char as "strings must be encoded in UTF-8").
export LANG=C.UTF-8 LC_ALL=C.UTF-8

FRONT_BRANCH="${FRONT_BRANCH:-master}"
BACK_BRANCH="${BACK_BRANCH:-main}"
FRONT_URL="https://github.com/playchess2earn-com/playchess2earn-front"
BACK_URL="https://github.com/playchess2earn-com/playchess2earn-back"
SYNC_INTERVAL="${SYNC_INTERVAL:-900}"
CLAUDE_MODEL="${CLAUDE_MODEL:-claude-opus-4-8}"
API="https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}"
# Comma-separated allowlist of Telegram user ids (spaces ignored), comma-bounded
# for exact membership tests below.
ALLOWLIST=",${TELEGRAM_ALLOW_FROM// /},"
# Tools claude may use to answer (read-only analysis + the /progress fan-out).
ALLOWED_TOOLS="Read,Grep,Glob,Bash,Task,WebFetch,WebSearch,TodoWrite"
SYS_PROMPT="You are the playchess2earn progress assistant, reached over Telegram. The working directory is the frontend Flutter repo (branch ${FRONT_BRANCH}); the backend repo is at ${PC2E_BACKEND_DIR}. Use the /progress skill for any progress/coverage question. Keep answers concise and readable on a phone."

# --- git auth via credential helper (token never lands in repo configs) --------
git config --global credential.helper \
  '!f() { echo username=x-access-token; echo "password=${GITHUB_TOKEN}"; }; f'
git config --global advice.detachedHead false

sync_repo() {  # url dir branch
  local url="$1" dir="$2" br="$3"
  if [ -d "$dir/.git" ]; then
    git -C "$dir" fetch --depth 1 origin "$br" && git -C "$dir" reset --hard "origin/$br"
  else
    git clone --depth 1 --branch "$br" "$url" "$dir"
  fi
}

# Place bot-bundled assets into the clone. Re-run after every sync — a re-clone or
# reset would otherwise drop them (the skill isn't in origin; the catalog is
# gitignored). Image-baked, so independent of any GitHub push.
place_assets() {
  mkdir -p "$FRONT/.claude/skills/progress" "$FRONT/design"
  cp -f /opt/bot-assets/skills/progress/SKILL.md "$FRONT/.claude/skills/progress/SKILL.md"
  cp -f /opt/bot-assets/map-data.jsx "$FRONT/design/map-data.jsx"
}

echo "[bot] syncing repos…"
sync_repo "$FRONT_URL" "$FRONT" "$FRONT_BRANCH"
sync_repo "$BACK_URL"  "$BACK"  "$BACK_BRANCH"
place_assets

# background refresh loop
(
  while true; do
    sleep "$SYNC_INTERVAL"
    sync_repo "$FRONT_URL" "$FRONT" "$FRONT_BRANCH" >/dev/null 2>&1 || true
    sync_repo "$BACK_URL"  "$BACK"  "$BACK_BRANCH"  >/dev/null 2>&1 || true
    place_assets >/dev/null 2>&1 || true
  done
) &

# skip first-run gates for `claude -p` (onboarding/theme, per-dir trust, autoupdate)
cat > /root/.claude.json <<JSON
{"hasCompletedOnboarding":true,"autoUpdates":false,"projects":{"$FRONT":{"hasTrustDialogAccepted":true,"allowedTools":[]}}}
JSON

# --- helpers ------------------------------------------------------------------
send_tg() {  # chat_id text  — chunk to Telegram's 4096-char limit
  local chat="$1" text="$2" chunk
  [ -z "$text" ] && text="(пустой ответ)"
  while [ -n "$text" ]; do
    chunk="${text:0:3500}"     # CHARACTERS (UTF-8 locale) — keep < Telegram's 4096
    text="${text:3500}"
    curl -s "$API/sendMessage" \
      --data-urlencode "chat_id=${chat}" \
      --data-urlencode "text=${chunk}" >/dev/null || true
  done
}

answer_with_claude() {  # prompt  -> prints answer
  cd "$FRONT"
  timeout 600 claude -p "$1" \
    --model "$CLAUDE_MODEL" \
    --strict-mcp-config \
    --allowedTools "$ALLOWED_TOOLS" \
    --append-system-prompt "$SYS_PROMPT" 2>/tmp/claude.err \
    || printf '⚠️ Ошибка обработки. %s' "$(tail -c 300 /tmp/claude.err 2>/dev/null)"
}

# --- poll loop ----------------------------------------------------------------
echo "[bot] polling Telegram as the only consumer…"
offset=0
while true; do
  resp=$(curl -s "${API}/getUpdates?offset=${offset}&timeout=30&allowed_updates=%5B%22message%22%5D") || { sleep 3; continue; }
  echo "$resp" | jq -e '.ok == true' >/dev/null 2>&1 || { sleep 3; continue; }
  n=$(echo "$resp" | jq '.result | length')
  [ "$n" -eq 0 ] && continue
  offset=$(echo "$resp" | jq '.result[-1].update_id + 1')

  while read -r upd; do
    [ -z "$upd" ] && continue
    from=$(echo "$upd" | jq -r '.message.from.id // empty')
    chat=$(echo "$upd" | jq -r '.message.chat.id // empty')
    text=$(echo "$upd" | jq -r '.message.text // empty')
    [ -z "$text" ] && continue
    case "$ALLOWLIST" in
      *",$from,"*) ;;                                   # allowlisted
      *) echo "[bot] dropped message from $from (not allowlisted)"; continue ;;
    esac
    echo "[bot] handling: ${text:0:60}"
    curl -s "$API/sendChatAction" --data-urlencode "chat_id=${chat}" -d action=typing >/dev/null || true
    # strip a leading "/" so "/progress …" isn't parsed by claude -p as a CLI
    # slash-command (which fails with "Unknown command"); the skill auto-triggers.
    prompt="${text#/}"
    ans=$(answer_with_claude "$prompt")
    send_tg "$chat" "$ans"
  done < <(echo "$resp" | jq -c '.result[]')
done
