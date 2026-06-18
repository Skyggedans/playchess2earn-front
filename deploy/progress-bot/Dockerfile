# playchess2earn progress-bot — a 24/7 Telegram listener that runs the /progress
# skill (and answers code questions) against fresh clones of the front/back repos.
#
# Toolchain (validated in the prototype):
#   node  — Claude Code CLI            bun   — telegram MCP server (.mcp.json: "bun")
#   git   — repo sync into the volume  tmux  — kept for interactive debugging
FROM node:22-bookworm-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
        git curl unzip ca-certificates jq \
    && rm -rf /var/lib/apt/lists/*

# bun
RUN curl -fsSL https://bun.sh/install | bash \
    && ln -s /root/.bun/bin/bun /usr/local/bin/bun

# Claude Code CLI
RUN npm install -g @anthropic-ai/claude-code

RUN node --version && bun --version && git --version && claude --version

# Bot-bundled assets placed into the clone at runtime (the /progress skill, and
# design/map-data.jsx which is gitignored so never arrives via the clone).
COPY vendor/ /opt/bot-assets/

COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

# State lives on volumes (see compose): ~/.claude (plugin + pairing) and /state/repos.
WORKDIR /state/repos
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
