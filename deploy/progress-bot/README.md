# progress-bot

A containerized, always-on Telegram bot that runs the [`/progress`](../../.claude/skills/progress/SKILL.md)
skill (and answers code questions) against **fresh clones** of the front/back
repos — it never touches your local working copies.

Reports don't land in the chat. Each run renders the audit onto a published
**Artifact page** on claude.ai and the DM gets a couple of lines plus the link.

## How it works

A **print-mode bridge** (not the experimental `--channels` feature, which doesn't
inject inbound messages headless). The container's entrypoint:

1. shallow-clones `playchess2earn-front@master` + `playchess2earn-back@main` into
   `/state/repos` and hard-resets them to `origin` every 15 min,
2. polls Telegram itself (`getUpdates`) as the **sole** consumer of the bot token,
3. for each message from the allowlisted user, runs `claude -p "<message>"` in the
   frontend repo (so the `/progress` skill loads; backend at `$PC2E_BACKEND_DIR`),
4. sends the answer back via the Telegram Bot API (chunked to 4096 chars).

For a scored run, step 3 also fills
[`report-template.html`](../../.claude/skills/progress/report-template.html)
and publishes it with the `Artifact` tool, so the chat reply is a summary and a
URL rather than several screens of markdown.

The container is the security boundary: Claude's shell access and credentials stay
inside it, repos are clones in a volume — nothing on the host is mutated.

> ⚠️ One `getUpdates` consumer per bot token. While this container runs, do **not**
> run an interactive `claude --channels` session on the same token — they fight and
> the bot goes silent. Use a separate bot for interactive use.

## The report page

Every target — a zone, a screen, or `overview` — owns **one permanent URL** that
is re-published in place, so a bookmark stays current and the page carries the
history of past measurements as a sparkline. The bot keeps that mapping in
`/state/bot/artifacts.json` on the `bot-state` volume:

```json
{"targets": {"wallet": {"url": "https://claude.ai/code/artifact/…",
                        "title": "Готовность · Кошелёк",
                        "history": [{"date": "2026-08-04", "overall": 2}]}}}
```

The registry is also what wires the pages together: the overview links each zone
row to that zone's own page, a zone page carries a «← Все зоны» back-link, and a
zone run patches the already-published overview so its new link goes live
without waiting for the next full run. A zone that has never been measured stays
plain text — there is nothing to link to yet.

That patch is the bot's job, not the analysis run's: it edits the stored
`overview.html` with `jq` and re-publishes it through a separate one-line
`claude -p` call. Asked of the analysis run instead — as the last of several
steps — it was skipped about half the time.

Claude reads that registry, publishes (passing the known `url` so the same page
updates), and hands back `{target, overall, url, title}` in
`/state/bot/last-result.json`; the bot folds it into the registry and appends
today's point. Re-running a target the same day replaces that day's point rather
than stacking a second one. Delete the registry to start every page fresh.

> ⚠️ Artifacts are **private to the account behind `CLAUDE_CODE_OAUTH_TOKEN`**.
> They open for the token's owner while signed in to claude.ai. If
> `TELEGRAM_ALLOW_FROM` lists several people, the others get a link they can't
> open until the artifact is shared from claude.ai.

### File delivery (API key)

The Artifact tool exists only under a claude.ai login. The CLI drops it whenever
`ANTHROPIC_API_KEY` is the auth source, even with `CLAUDE_CODE_OAUTH_TOKEN` set
beside it, and no flag brings it back. So the bot has a second route,
`REPORT_DELIVERY=file`. It renders the same page from the same template and sends
it into the chat as `progress-<target>-<date>.html`, right after the summary. The
page is meant to be opened in a desktop browser. The sent copy gets the
`<!doctype>`, the UTF-8 `charset` and the ♟️ favicon that a claude.ai host used to
supply. Without them a page opened from disk turns its Cyrillic into mojibake.

`REPORT_DELIVERY` defaults to `auto`: `file` when `ANTHROPIC_API_KEY` is set, and
`artifact` otherwise. A file page has no cross-links, because nothing to link to
exists. The history and the sparkline still work: the bot keeps the registry
either way and leaves a target's old URL in place, so switching back to Artifacts
updates the same page instead of creating a new one.

## Setup

```sh
cp .env.example .env                      # TELEGRAM_BOT_TOKEN, GITLAB_TOKEN, TELEGRAM_ALLOW_FROM
docker compose build
docker compose run --rm -it bot auth      # 1) prints a Claude OAuth token (sk-ant-oat01-…)
# 2) paste that token into .env as CLAUDE_CODE_OAUTH_TOKEN
docker compose up -d                      # 3) start the bot
docker compose logs -f                    # watch it sync repos + poll
```

**Step 1 (auth)** runs `claude setup-token` interactively — sign in with your
Claude **subscription**. It **prints** a long-lived OAuth token (valid ~1 year, no
API billing) and does *not* store it — copy it into `.env` as
`CLAUDE_CODE_OAUTH_TOKEN` (step 2), which `claude` reads from the environment.

Then just DM the bot. Get your numeric Telegram id from
[@userinfobot](https://t.me/userinfobot) for `TELEGRAM_ALLOW_FROM` — only that id
is answered; everything else is dropped (logged as `dropped message from …`).

### Tokens (`.env`)

| Var | Notes |
|-----|-------|
| `TELEGRAM_BOT_TOKEN` | The bot's BotFather token. Dedicate this bot to the container — see the one-consumer warning above. |
| `GITLAB_TOKEN` | `read_repository` on the two private projects in gitlab.com/playchess2earn — a group deploy token (set `GITLAB_TOKEN_USER` to its username) or a personal access token; used via a credential helper, never persisted to repo configs. |
| `CLAUDE_CODE_OAUTH_TOKEN` | Claude subscription token from the `auth` step (`sk-ant-oat01-…`). Or use `ANTHROPIC_API_KEY` instead, billed per token. Reports then arrive as files, see [File delivery](#file-delivery-api-key). A Team/Enterprise org can block subscriptions in Claude Code, and the bot then answers "Your organization has disabled Claude subscription access for Claude Code". |
| `REPORT_DELIVERY` | Optional: `auto` (default), `artifact` or `file`. |
| `TELEGRAM_ALLOW_FROM` | Your numeric Telegram user id — the only sender the bot answers. |

## Usage

DM the bot anything. For progress: `/progress`, `/progress <zone>` (e.g.
`/progress wallet`), or `/progress <screen> deep`. Plain questions about the code
work too.

## Notes / caveats

- Validated end-to-end: poll → `claude -p` → reply.
- `claude -p` runs with
  `--allowedTools "Read,Grep,Glob,Bash,Task,WebFetch,WebSearch,TodoWrite,Write,Edit,Artifact"`
  and `--strict-mcp-config` (no MCP servers) — read-only analysis + the `/progress`
  fan-out, plus what publishing needs. `--add-dir` covers the backend clone and
  `/state/bot`.
- The entrypoint exports **`CLAUDE_CODE_ARTIFACT=1`**. Headless `claude -p` hides
  the `Artifact` tool without it — the tool is simply absent, even when named in
  `--allowedTools`, and claude falls back to pasting the whole report into the
  chat. If reports suddenly arrive as text, check this first.
- Each request has a 900s timeout (`CLAUDE_TIMEOUT`); replies are still chunked,
  which now only matters for the fallback path.
- Cost: idle polling is ~free; a full `/progress` overview fans out ~7 sub-agents.
  Prefer focused `/progress <zone>` over the bot to keep per-request cost down.
- If the bot goes silent, the usual cause is a second `getUpdates` consumer on the
  same token (an interactive `--channels` session or an orphaned `bun server.ts`).
