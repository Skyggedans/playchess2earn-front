#!/usr/bin/env bash
# progress-bot — print-mode Telegram bridge.
# We poll Telegram ourselves and run `claude -p` per message, then send the
# answer back via the Bot API. No --channels / telegram plugin (its headless
# inbound injection doesn't fire), so this poller is the only getUpdates consumer.
#
# Reports do not go into the chat text: claude renders them into an HTML page and
# the chat gets a short summary. How the page travels is REPORT_DELIVERY (below):
# published as an Artifact on claude.ai with a link, or sent into the chat as an
# .html file. On an Artifact each target (zone/screen, or "overview") keeps ONE
# permanent URL that is re-published in place, so a bookmark stays current. Either
# way the page carries the measurement history. The bot owns that state in
# /state/bot; claude only reads it and reports back through last-result.json.
set -euo pipefail

export HOME=/root

# One-time auth helper:  docker compose run --rm -it bot auth
# Prints a subscription OAuth token to paste into .env as CLAUDE_CODE_OAUTH_TOKEN.
if [ "${1:-}" = "auth" ]; then
  exec claude setup-token
fi

: "${TELEGRAM_BOT_TOKEN:?set TELEGRAM_BOT_TOKEN}"
: "${GITLAB_TOKEN:?set GITLAB_TOKEN}"
: "${TELEGRAM_ALLOW_FROM:?set TELEGRAM_ALLOW_FROM (your numeric Telegram user id)}"
if [ -z "${CLAUDE_CODE_OAUTH_TOKEN:-}" ] && [ -z "${ANTHROPIC_API_KEY:-}" ]; then
  echo "[bot] NOT AUTHENTICATED — set CLAUDE_CODE_OAUTH_TOKEN (or ANTHROPIC_API_KEY) in .env"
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
# `claude -p` hides the Artifact tool from headless sessions unless this is set
# (verified: without it the tool is absent even with --allowedTools Artifact).
export CLAUDE_CODE_ARTIFACT=1

# Bot-owned state, on its own volume: which artifact belongs to which target,
# the per-target history, the render scratch dir, and claude's result handoff.
BOT_STATE=/state/bot
REGISTRY="$BOT_STATE/artifacts.json"
RESULT="$BOT_STATE/last-result.json"
RENDER_DIR="$BOT_STATE/render"
# UTF-8 locale so bash ${var:0:N} counts CHARACTERS (Telegram rejects chunks cut
# mid-multibyte-char as "strings must be encoded in UTF-8").
export LANG=C.UTF-8 LC_ALL=C.UTF-8

FRONT_BRANCH="${FRONT_BRANCH:-master}"
BACK_BRANCH="${BACK_BRANCH:-main}"
FRONT_URL="https://gitlab.com/playchess2earn/playchess2earn-front.git"
BACK_URL="https://gitlab.com/playchess2earn/playchess2earn-back.git"
SYNC_INTERVAL="${SYNC_INTERVAL:-900}"
CLAUDE_MODEL="${CLAUDE_MODEL:-claude-opus-4-8}"
API="https://api.telegram.org/bot${TELEGRAM_BOT_TOKEN}"
# Comma-separated allowlist of Telegram user ids (spaces ignored), comma-bounded
# for exact membership tests below.
ALLOWLIST=",${TELEGRAM_ALLOW_FROM// /},"
CLAUDE_TIMEOUT="${CLAUDE_TIMEOUT:-900}"

# Where a rendered report goes:
#   artifact — published onto claude.ai with the Artifact tool; the chat gets the link.
#   file     — the bot sends the rendered page into the chat as an .html document.
# The Artifact tool exists only under a claude.ai login: the CLI drops it whenever
# the auth source is ANTHROPIC_API_KEY, even with CLAUDE_CODE_OAUTH_TOKEN set
# beside it, and no flag brings it back. So `auto` means `file` under an API key.
REPORT_DELIVERY="${REPORT_DELIVERY:-auto}"
case "$REPORT_DELIVERY" in
  artifact|file) ;;
  *)
    [ "$REPORT_DELIVERY" = auto ] || echo "[bot] unknown REPORT_DELIVERY=$REPORT_DELIVERY — using auto"
    if [ -n "${ANTHROPIC_API_KEY:-}" ]; then REPORT_DELIVERY=file; else REPORT_DELIVERY=artifact; fi
    ;;
esac

# Read-only analysis + the /progress fan-out, plus what delivery needs: Write to
# fill the report template, and Artifact to publish it when that is the route.
ALLOWED_TOOLS="Read,Grep,Glob,Bash,Task,WebFetch,WebSearch,TodoWrite,Write,Edit"

if [ "$REPORT_DELIVERY" = artifact ]; then
  ALLOWED_TOOLS="$ALLOWED_TOOLS,Artifact"
  CONTRACT="a report goes onto an Artifact page, never into the chat"
  STEPS_DELIVERY=$(cat <<PROMPT
4. Cross-link from the registry so the pages form a set: on the overview, give each zones[] and screens[] entry the url of that target's own page when the registry has one (the row becomes a link); on a zone or screen page, set overviewUrl to the overview's url (adds a back-link). Leave the field out when the registry has nothing.
5. Publish with the Artifact tool: file_path=${RENDER_DIR}/<target>.html, favicon="♟️", description=<one Russian sentence>. If the registry already holds a url for this target, pass it as url= so the SAME page is updated in place and its link keeps working. Omit url only for a target that has none yet.
6. Write ${RESULT} with exactly this shape:
   {"target": "<id>", "overall": <integer 0-100>, "url": "<url returned by Artifact>", "title": "<page title>"}
   Use "target": null for a one-off answer that should not claim a permanent link, and omit "overall" when the run produced no score.
7. Reply in the chat with at most six short Russian lines: the headline number with its change since the previous measurement, one line on what moved, and the URL on a line of its own. Never paste the report body into the reply.
PROMPT
)
else
  CONTRACT="a report goes into a standalone HTML page that the bot sends to the chat as a file, never into the chat text"
  STEPS_DELIVERY=$(cat <<PROMPT
4. Do not cross-link: leave every url and overviewUrl out of the JSON, even where the registry holds one. The page travels as a standalone file, so a link to another page would lead nowhere.
5. Do not publish. This deployment has no Artifact tool; the bot itself attaches ${RENDER_DIR}/<target>.html to the chat right after your reply. This replaces the publish step of the skill's "Отчёт-артефакт".
6. Write ${RESULT} with exactly this shape:
   {"target": "<id>", "overall": <integer 0-100>, "title": "<page title>"}
   The bot sends the page only when "target" names it, so a scored report must carry its target id. Use "target": null only for a one-off answer that rendered no page, and omit "overall" when the run produced no score.
7. Reply in the chat with at most six short Russian lines: the headline number with its change since the previous measurement, one line on what moved, and a nudge towards the next run. No URL: the page follows as a file. Never paste the report body into the reply.
PROMPT
)
fi

SYS_PROMPT=$(cat <<PROMPT
You are the playchess2earn progress assistant, reached over Telegram. The working directory is the frontend Flutter repo (branch ${FRONT_BRANCH}); the backend repo is at ${PC2E_BACKEND_DIR}. Use the /progress skill for any progress or coverage question. Reports are written in Russian.

OUTPUT CONTRACT — ${CONTRACT}.

Short answers (the /progress menu, a one-paragraph question, an error, a clarification) stay inline as plain text. Do not publish or render anything for those.

For anything that is a report, an audit, a scored table, or longer than about 1200 characters:

1. Read ${REGISTRY} — the registry of pages already rendered:
   {"targets": {"<id>": {"url": "...", "title": "...", "history": [{"date": "YYYY-MM-DD", "overall": NN}]}}}
2. Decide the target id this run is about: a zone or screen id from the design catalog, or "overview" for a full run. Find its entry in the registry.
3. Copy .claude/skills/progress/report-template.html to ${RENDER_DIR}/<target>.html. Replace its <title> and the JSON fenced by the BEGIN REPORT DATA / END REPORT DATA marker comments — anchor the edit on those markers, not on the <script> tag, then re-read the file to confirm the data landed between them. A run that writes anywhere else leaves the seed JSON in place and delivers an empty page. Change nothing else — the page renders itself from that JSON. The field reference is in the /progress skill under "Отчёт-артефакт".
   Fill "history" with the registry entry's history as-is. Do NOT add this run's own number to it; the template appends today's point itself.
${STEPS_DELIVERY}

Keep chat replies readable on a phone.
PROMPT
)

# --- git auth via credential helper (token never lands in repo configs) --------
# A personal access token takes any username; a deploy token needs its own.
GITLAB_TOKEN_USER="${GITLAB_TOKEN_USER:-oauth2}"
git config --global credential.helper \
  '!f() { echo "username=${GITLAB_TOKEN_USER}"; echo "password=${GITLAB_TOKEN}"; }; f'
git config --global advice.detachedHead false

sync_repo() {  # url dir branch
  local url="$1" dir="$2" br="$3"
  if [ -d "$dir/.git" ]; then
    # A clone made before the move to GitLab still points at GitHub.
    git -C "$dir" remote set-url origin "$url"
    git -C "$dir" fetch --depth 1 origin "$br" && git -C "$dir" reset --hard "origin/$br"
  else
    git clone --depth 1 --branch "$br" "$url" "$dir"
  fi
}

# Place into the clone the one asset the clone cannot bring: `design/map-data.jsx`
# is gitignored (.gitignore: `design/`), so it never arrives with a checkout and
# has to be image-baked. Re-run after every sync, because `reset --hard` drops it.
#
# The skill and its report template used to be copied here too, on the reasoning
# that they were not in origin. They are — both are tracked — so the copy stopped
# protecting them and started overwriting them: a sync would fetch the current
# skill and this function would immediately replace it with whatever was baked
# into the image. That is not hypothetical. The image of 2026-06-18 carried a
# 225-line skill; by 2026-08-28 the tracked one was 378 lines and scored a zone
# 19 points differently, and the bot could not have reached it by any route.
#
# So: vendor only what git cannot deliver, and let the checkout win everywhere
# else. If something here ever needs pinning again, pin it by commit, not by copy.
place_assets() {
  # A symlink, not a copy: `design/` is 79 MB and re-copying it every sync would
  # be pure waste. git never touches the path because it is gitignored, so the
  # link survives `reset --hard`. If the mount is missing, fall back to the
  # baked catalog so the bot still answers `menu` and says what it cannot do.
  if [ -d /opt/design ]; then
    rm -rf "$FRONT/design"
    ln -sfn /opt/design "$FRONT/design"
  else
    echo "[bot] WARNING: /opt/design not mounted — the mockups are missing and"
    echo "[bot] every score will be a catalog reading, not a design comparison."
    mkdir -p "$FRONT/design"
    cp -f /opt/bot-assets/map-data.jsx "$FRONT/design/map-data.jsx"
  fi
}

mkdir -p "$RENDER_DIR"
[ -s "$REGISTRY" ] || echo '{"targets":{}}' > "$REGISTRY"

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
      --data-urlencode "text=${chunk}" \
      -d disable_web_page_preview=true >/dev/null || true
  done
}

# </dev/null matters: the poll loop's stdin is the jq stream of pending updates,
# and `claude -p` reads stdin even when the prompt is an argument — without it a
# batch of two messages loses the second one.
answer_with_claude() {  # prompt  -> prints answer
  cd "$FRONT"
  rm -f "$RESULT"          # stale handoff must never be merged into the registry
  timeout "$CLAUDE_TIMEOUT" claude -p "$1" \
    --model "$CLAUDE_MODEL" \
    --strict-mcp-config \
    --add-dir "$BACK" --add-dir "$BOT_STATE" \
    --allowedTools "$ALLOWED_TOOLS" \
    --append-system-prompt "$SYS_PROMPT" </dev/null 2>/tmp/claude.err \
    || printf '⚠️ Ошибка обработки. %s' "$(tail -c 300 /tmp/claude.err 2>/dev/null)"
}

result_field() {  # key -> value from claude's handoff, empty if absent/broken
  [ -s "$RESULT" ] || return 0
  jq -r --arg k "$1" '.[$k] // empty' "$RESULT" 2>/dev/null || true
}

# Fold claude's handoff into the registry: remember the target's permanent URL
# and append today's score. Re-running a target the same day replaces that
# day's point rather than stacking a second one. A file run has no URL, so it
# keeps whatever URL the target already had: switching back to Artifacts then
# re-publishes onto the same page instead of minting a new one.
merge_result() {
  local target url title overall today tmp
  target=$(result_field target)
  url=$(result_field url)
  [ -z "$target" ] && return 0                              # a one-off answer
  # An artifact run that came back without a url never published: remember nothing.
  if [ "$REPORT_DELIVERY" = artifact ] && [ -z "$url" ]; then return 0; fi
  title=$(result_field title)
  overall=$(result_field overall)
  today=$(date -I)
  tmp="$REGISTRY.tmp"
  jq --arg t "$target" --arg url "$url" --arg title "$title" \
     --arg overall "$overall" --arg date "$today" '
       .targets[$t] = ((.targets[$t] // {})
         | if $url == "" then . else .url = $url end
         | .title = (if $title == "" then (.title // $t) else $title end)
         | .history = ((.history // [] | map(select(.date != $date)))
             + (if $overall == "" then [] else [{date: $date, overall: ($overall | tonumber | round)}] end)
             | sort_by(.date) | .[-24:]))
     ' "$REGISTRY" > "$tmp" 2>/dev/null && mv "$tmp" "$REGISTRY" \
     || { rm -f "$tmp"; echo "[bot] registry merge failed for $target"; }
}

# The page renders from ONE json block; a run that fills the wrong spot leaves
# the seed data in place and publishes an empty report. Catch that before the
# link goes out, rather than sending a link to a blank page.
render_carries_data() {
  local target file json
  target=$(result_field target)
  [ -z "$target" ] && return 0                        # nothing was published
  file="$RENDER_DIR/$target.html"
  [ -f "$file" ] || return 0
  json=$(awk '/BEGIN REPORT DATA/{f=1; next} /END REPORT DATA/{f=0} f' "$file" \
         | sed 's|<script[^>]*>||; s|</script>||')
  printf '%s' "$json" | jq -e --arg t "$target" '.target == $t' >/dev/null 2>&1
}

# The overview links each zone to that zone's own page, but it was rendered
# before this zone existed. Patch its stored JSON here — deterministically, in
# jq — and re-publish, so a new zone link goes live without waiting for the next
# full overview run. Deliberately NOT asked of the analysis run: as the last of
# several steps it was skipped about half the time.
refresh_overview_links() {
  local target url ov ov_url json patched tmp
  target=$(result_field target)
  url=$(result_field url)
  if [ -z "$target" ] || [ -z "$url" ] || [ "$target" = "overview" ]; then return 0; fi
  ov="$RENDER_DIR/overview.html"
  [ -f "$ov" ] || return 0
  ov_url=$(jq -r '.targets.overview.url // empty' "$REGISTRY" 2>/dev/null || true)
  [ -z "$ov_url" ] && return 0

  json=$(awk '/BEGIN REPORT DATA/{f=1; next} /END REPORT DATA/{f=0} f' "$ov" \
         | sed 's|<script[^>]*>||; s|</script>||')
  patched=$(printf '%s' "$json" | jq --arg t "$target" --arg u "$url" '
      (.zones[]?   | select(.id == $t) | .url) = $u
    | (.screens[]? | select(.id == $t) | .url) = $u
  ' 2>/dev/null) || return 0
  # Nothing to add (no such row, or the link is already there) — leave it alone.
  [ -z "$patched" ] && return 0
  if [ "$(printf '%s' "$json" | jq -S -c . 2>/dev/null)" = "$(printf '%s' "$patched" | jq -S -c .)" ]; then
    return 0
  fi

  tmp="$ov.tmp"
  awk '{print} /BEGIN REPORT DATA/{exit}' "$ov" > "$tmp"
  printf '<script type="application/json" id="report">\n%s\n</script>\n' "$patched" >> "$tmp"
  awk '/END REPORT DATA/{f=1} f{print}' "$ov" >> "$tmp"
  mv "$tmp" "$ov"
  echo "[bot] overview now links $target — re-publishing it"
  republish "$ov" "$ov_url"
}

# Mechanical re-publish of a file already rendered. Its own tiny claude call:
# the Artifact tool is model-facing, and a short single-purpose prompt is far
# more reliable here than one more step tacked onto a long analysis run.
republish() {  # file url
  cd "$FRONT"
  timeout 240 claude -p "Publish the already-rendered file $1 with the Artifact tool: file_path=\"$1\", url=\"$2\", favicon=\"♟️\". This local file is the authoritative copy of that page, so on a version conflict publish again with force set to true rather than trying to fetch the published version. Do not edit or re-render the file. Reply with the resulting URL and nothing else." \
    --model "$CLAUDE_MODEL" \
    --strict-mcp-config \
    --add-dir "$BOT_STATE" \
    --allowedTools "Read,Artifact" </dev/null >/dev/null 2>&1 \
    || echo "[bot] overview re-publish failed (its link will refresh on the next overview run)"
}

# File delivery: send the rendered page into the chat as an .html document. The
# template is a page fragment, made to be hosted by claude.ai: it opens straight
# on <title>, with no doctype and no charset. Opened from a downloads folder, a
# browser would guess the encoding (Cyrillic turns to mojibake) and lay it out in
# quirks mode. So the copy that is sent gets both, plus the ♟️ favicon the
# Artifact tool used to add, and a dated name so a downloads folder sorts by run.
send_report_file() {  # chat
  local chat="$1" target src out resp
  [ "$REPORT_DELIVERY" = file ] || return 0
  target=$(result_field target)
  [ -z "$target" ] && return 0                              # nothing was rendered
  case "$target" in
    *[!A-Za-z0-9_-]*) echo "[bot] refusing to send a page for target '$target'"; return 0 ;;
  esac
  src="$RENDER_DIR/$target.html"
  if [ ! -f "$src" ]; then
    echo "[bot] no rendered page for $target"
    send_tg "$chat" "⚠️ Страница отчёта не отрендерилась — файла нет."
    return 0
  fi
  mkdir -p "$RENDER_DIR/out"
  out="$RENDER_DIR/out/progress-$target-$(date -I).html"
  {
    printf '<!doctype html>\n<meta charset="utf-8">\n'
    printf '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
    printf '%s\n' '<link rel="icon" href="data:image/svg+xml,<svg xmlns=%22http://www.w3.org/2000/svg%22 viewBox=%220 0 100 100%22><text y=%22.9em%22 font-size=%2290%22>♟️</text></svg>">'
    cat "$src"
  } > "$out"
  resp=$(curl -s "$API/sendDocument" \
    -F "chat_id=${chat}" \
    -F "document=@${out};type=text/html") || resp=""
  if ! printf '%s' "$resp" | jq -e '.ok == true' >/dev/null 2>&1; then
    echo "[bot] sendDocument failed for $target: $(printf '%s' "$resp" | jq -r '.description // empty' 2>/dev/null)"
    send_tg "$chat" "⚠️ Не удалось отправить файл отчёта."
  fi
}

# Safety net: if claude published but left the link out of its reply, add it.
with_link() {  # answer -> answer
  local ans="$1" url
  url=$(result_field url)
  if [ -n "$url" ] && [ "${ans#*"$url"}" = "$ans" ]; then
    printf '%s\n\n%s' "$ans" "$url"
  else
    printf '%s' "$ans"
  fi
}

# --- poll loop ----------------------------------------------------------------
echo "[bot] reports are delivered as: $REPORT_DELIVERY"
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
    if ! render_carries_data; then
      echo "[bot] WARNING: rendered page does not carry this run's data"
      ans="$ans
⚠️ Страница могла отрендериться пустой — проверь $( [ "$REPORT_DELIVERY" = file ] && echo "файл" || echo "по ссылке" )."
    fi
    merge_result
    refresh_overview_links
    send_tg "$chat" "$(with_link "$ans")"
    send_report_file "$chat"
  done < <(echo "$resp" | jq -c '.result[]')
done
