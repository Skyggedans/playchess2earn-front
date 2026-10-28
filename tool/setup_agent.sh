#!/usr/bin/env bash
# Installs the agent harness this repository is written for: the skills, the
# plugins and the MCP servers both developers' agents are expected to have.
# Safe to re-run, and it installs nothing that needs a token or an account.
#
# Separate from clean_setup.sh on purpose. That one builds the project and has
# to work on a bare machine and in CI; this one talks to npm, to the plugin
# marketplace and to the network, and none of that belongs in a build.
#
#   bash tool/setup_agent.sh             # install whatever is missing
#   bash tool/setup_agent.sh --check     # report only; exit 1 if incomplete
#   bash tool/setup_agent.sh --extras    # plus the optional personal tools
#   bash tool/setup_agent.sh --dry-run   # print the commands, run nothing
#
# What it does NOT do: write to your `~/.claude/settings.json`, set a model or
# an effort level, install anything that needs a login (Jira, Telegram, Figma,
# Firebase all authenticate per person), or index the repository — `codegraph
# init` walks every file and that is your decision, so it is only ever printed.
set -euo pipefail
cd "$(dirname "$0")/.."

MARKETPLACE=claude-plugins-official

IS_CHECK_ONLY=false
IS_DRY_RUN=false
WANTS_EXTRAS=false

for arg in "$@"; do
    case "$arg" in
        --check) IS_CHECK_ONLY=true ;;
        --dry-run) IS_DRY_RUN=true ;;
        --extras) WANTS_EXTRAS=true ;;
        -h|--help) sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $arg (try --help)" >&2; exit 2 ;;
    esac
done

missing=0

have() { command -v "$1" >/dev/null 2>&1; }
ok() { printf '  \033[32mok\033[0m    %s\n' "$1"; }
gap() { printf '  \033[33mmiss\033[0m  %-30s %s\n' "$1" "$2"; missing=$((missing + 1)); }
note() { printf '  \033[36mnote\033[0m  %-30s %s\n' "$1" "$2"; }

# Runs an install step, unless this is a report-only run.
run() {
    if [ "$IS_DRY_RUN" = true ]; then
        printf '  would run: %s\n' "$*"

        return 0
    fi

    if [ "$IS_CHECK_ONLY" = true ]; then
        return 0
    fi

    "$@"
}

# ---------------------------------------------------------------- prerequisites
#
# Not installed here: a package manager is the machine owner's business, and
# `sudo` inside a repository script is not something anybody should accept.
echo
echo "Prerequisites"

for tool in node npx claude git flutter dart; do
    if have "$tool"; then ok "$tool"; else gap "$tool" "install it first — nothing below works without it"; fi
done

# The committed .claude/settings.json hook pipes through jq. Without it the hook
# exits 0 and the dart-style reminder silently never fires.
if have jq; then ok "jq"; else gap "jq" "dnf install jq / apt install jq"; fi

if [ "$missing" -gt 0 ] && [ "$IS_CHECK_ONLY" = false ] && [ "$IS_DRY_RUN" = false ]; then
    echo
    echo "Install the missing prerequisites above, then run this again." >&2
    exit 1
fi

# --------------------------------------------------------------------- plugins
#
# The marketplace is the official one, already known to every Claude Code
# install, so there is no marketplace to add first.
#
#   superpowers          the process skills the house workflow is built on —
#                        brainstorming, TDD, systematic debugging, writing plans
#   remember             the session memory both of us read at startup
#   atlassian            Jira and Confluence; the workflow closes tickets there
#   playwright           drives the built web app — the browser passes that
#   chrome-devtools-mcp  check a change in the real app, console and network
echo
echo "Plugins"

installed_plugins=""

if have claude; then
    installed_plugins="$(claude plugin list 2>/dev/null || true)"
fi

for plugin in superpowers remember atlassian playwright chrome-devtools-mcp; do
    if printf '%s' "$installed_plugins" | grep -q "$plugin@$MARKETPLACE"; then
        ok "$plugin"
    elif [ "$IS_CHECK_ONLY" = true ]; then
        gap "$plugin" "claude plugin install $plugin@$MARKETPLACE -y"
    else
        run claude plugin install "$plugin@$MARKETPLACE" -y || gap "$plugin" "install refused — run it by hand"
    fi
done

# ---------------------------------------------------------------------- skills
#
# `skills` (the vercel-labs CLI) installs into ~/.agents/skills and links the
# result into ~/.claude/skills, which is why the check looks at the link rather
# than at a lock file. The agent id is `claude-code`; plain `claude` is refused.
echo
echo "Skills"

skill_installed() { [ -e "$HOME/.claude/skills/$1" ]; }

add_skill() { # <probe-name> <repo> <selector>
    if skill_installed "$1"; then
        ok "$1"
    elif [ "$IS_CHECK_ONLY" = true ]; then
        gap "$1" "npx -y skills add $2 -g -s '$3' -a claude-code -y"
    else
        run npx -y skills add "$2" -g -s "$3" -a claude-code -y || gap "$1" "install refused — run it by hand"
    fi
}

# Launching the app, tapping, screenshots, the widget tree, hot reload. The
# skill is half of it; the other half is the MCP server below and the
# `flutter_skill` package the app embeds in debug mode.
add_skill flutter-skill ai-dashboad/flutter-skill flutter-skill
add_skill find-skills vercel-labs/skills find-skills

# The two project skills are committed, not installed: .claude/skills/dart-style
# and .claude/skills/progress. dart-style is the house formatting contract and
# the PostToolUse hook points the agent at it by path.
for skill in dart-style progress; do
    if [ -f ".claude/skills/$skill/SKILL.md" ]; then
        ok "$skill (committed)"
    else
        gap "$skill" "missing from the checkout — git status, then git checkout -- .claude/"
    fi
done

# ----------------------------------------------------------------- MCP servers
#
# .mcp.json is committed, so a fresh clone sees the servers without anybody
# configuring anything; Claude Code asks you once whether to trust them. All
# this step has to do is make sure the commands that file names actually exist.
echo
echo "MCP servers"

if [ -f .mcp.json ]; then ok ".mcp.json (committed)"; else gap ".mcp.json" "missing from the checkout"; fi

# `flutter_skill` is a pub global binary, so it lands in ~/.pub-cache/bin —
# which is why .mcp.json names it bare rather than by path, and why that
# directory has to be on PATH for the server to start at all.
if have flutter_skill; then
    ok "flutter_skill"
elif [ "$IS_CHECK_ONLY" = true ]; then
    gap "flutter_skill" "flutter pub global activate flutter_skill"
else
    run flutter pub global activate flutter_skill || gap "flutter_skill" "install refused — run it by hand"
fi

case ":$PATH:" in
    *":$HOME/.pub-cache/bin:"*) ok "~/.pub-cache/bin on PATH" ;;
    *) gap "~/.pub-cache/bin on PATH" 'export PATH="$HOME/.pub-cache/bin:$PATH" in your shell profile' ;;
esac

# A server configured in BOTH scopes is a real fault, not untidiness: Claude
# Code starts the project one as well, and `flutter_skill` holds a single-
# instance lock, so the second start is refused and the tools go missing with
# "CONNECTION_CLOSED". Anybody who configured these by hand before the file was
# committed has both. Read from the config rather than asked of the CLI, so this
# stays offline — and only ever reported: deleting somebody's own user settings
# is not a repository script's business.
if [ -f .mcp.json ] && [ -f "$HOME/.claude.json" ] && have jq; then
    for server in $(jq -r '.mcpServers | keys[]' .mcp.json); do
        if jq -e --arg s "$server" '.mcpServers[$s] // empty' "$HOME/.claude.json" >/dev/null 2>&1; then
            note "$server" "also in user scope — claude mcp remove $server -s user"
        fi
    done
fi

# codegraph answers "what calls this" over a pre-built index instead of a grep
# sweep. Self-contained npm package; the index itself is yours to build.
if have codegraph; then
    ok "codegraph"
elif [ "$IS_CHECK_ONLY" = true ]; then
    gap "codegraph" "npm i -g @colbymchenry/codegraph"
else
    run npm i -g @colbymchenry/codegraph || gap "codegraph" "install refused — run it by hand"
fi

if [ -d .codegraph ]; then
    ok "codegraph index"
else
    note "codegraph index" "optional: codegraph init . (walks every file; your call)"
fi

# ---------------------------------------------------------------- optional kit
echo
echo "Optional"

# The interaction tools need the SDK inside the running app:
#   flutter pub add flutter_skill
#   if (kDebugMode) FlutterSkillBinding.ensureInitialized();  // before runApp
# It is a regular dependency, so it is added deliberately and mentioned in the
# commit — not something this script does behind your back.
if grep -q "^  flutter_skill:" pubspec.yaml 2>/dev/null; then
    ok "flutter_skill in pubspec"
else
    note "flutter_skill SDK" "not embedded: the MCP interaction tools will say 'SDK not found'"
fi

if [ "$WANTS_EXTRAS" = true ]; then
    # Public, useful, and nobody's definition of required: a GitHub/GitLab
    # plugin for PR work, figma for the design hand-off, and rtk, which filters
    # the output of git/grep/find before it reaches the context window.
    for plugin in github gitlab figma; do
        if printf '%s' "$installed_plugins" | grep -q "$plugin@$MARKETPLACE"; then
            ok "$plugin"
        elif [ "$IS_CHECK_ONLY" = true ]; then
            # A note, not a gap: --extras is optional and must not fail --check.
            note "$plugin" "claude plugin install $plugin@$MARKETPLACE -y"
        else
            run claude plugin install "$plugin@$MARKETPLACE" -y || gap "$plugin" "install refused"
        fi
    done

    if have rtk; then
        ok "rtk"
    else
        note "rtk" "https://github.com/rtk-ai/rtk — NB a different project of the same name exists on crates.io"
    fi

    cat <<'EXTRAS'

  rtk only filters commands once a PreToolUse hook routes them through it. That
  hook belongs to your user settings, not to this repository, so here it is to
  paste into ~/.claude/settings.json yourself:

      "hooks": { "PreToolUse": [ { "matcher": "Bash",
        "hooks": [ { "type": "command", "command": "rtk hook claude" } ] } ] }

  NB rtk does not rewrite flutter/dart commands (rtk-ai/rtk#2179), so in this
  repository wrap them yourself: `rtk err -- flutter analyze`,
  `rtk test -- flutter test`.

  Left out of this script altogether, because each needs your own account or a
  local model: the Jira/Confluence login (the atlassian plugin prompts on first
  use), Telegram, Firebase, and the local Ollama reviewer.
EXTRAS
fi

# --------------------------------------------------------------------- verdict
echo

if [ "$missing" -gt 0 ]; then
    echo "$missing thing(s) above still missing."

    if [ "$IS_CHECK_ONLY" = true ]; then
        exit 1
    fi

    exit 0
fi

echo "Harness complete."
echo
echo "Next:"
echo "  bash tool/setup_agent.sh --check   # the same report, any time"
echo "  claude                             # /plugin and /mcp list what loaded"
