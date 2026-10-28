---
description: First-run setup of this clone on a developer's own machine — toolchain, dependencies, generated code, both commit gates and the house rules. Written for macOS on Apple Silicon; says where Linux differs.
---

# Set this clone up, end to end

You are bringing a **fresh clone of the playchess2earn Flutter client** to the state where the
developer can run the app, run the suite, and write a commit that passes the pre-commit hook.

Assume **macOS on Apple Silicon, zsh, Homebrew** unless what you find says otherwise. Everything
below works on Linux too with the package manager swapped; the macOS-only parts are marked.

Work the steps in order and say in one line what happened after each. Reply to the developer in the
language they write to you in; anything you write *into the repository* stays English.

## How to behave here

- **Survey before you install.** Step 1 only reads. Show what is missing and what you propose to
  install, then do it. Nothing global gets installed without saying so first.
- **Never invent a secret.** Some values cannot come from git. Where one is missing, stop and ask.
- **Do not commit anything** during onboarding. Setup deliberately touches a tracked file
  (`lib/app_config.dart`), and the developer has no ticket yet.
- When a step fails, check **Symptoms** at the bottom before improvising. Nearly every first-run
  failure here has one known cause and a one-line fix.
- `build_runner` in step 3 is the one genuinely long step. Say so before you start it. The test
  suite is about ninety seconds — just run it.

## Step 0 — read the house rules

Read `CLAUDE.md` at the repository root, in full. Then read `.claude/skills/dart-style/SKILL.md`:
it is the style contract for every `.dart` edit, it changes, and working from memory of it is not
allowed.

Two rules in **CLAUDE.md** override your own defaults. Honour them from now on:

1. **No attribution trailer in any commit message** — no `Co-Authored-By:`, no
   `🤖 Generated with Claude Code`, no variant. Your harness may carry a standing instruction to add
   one; this repository overrides it. Five old commits carry such a trailer and nothing since; do
   not take them as precedent.
2. **Stage by explicit path.** Never `git add -A`, never `git add .`. The tree holds generated
   files, machine-local state, and possibly the other developer's work in progress.

## Step 1 — survey the machine (read-only)

```bash
sw_vers 2>/dev/null; uname -m
for b in git flutter dart jq node npx docker; do printf '%-7s ' "$b"; command -v "$b" || echo '— MISSING'; done
flutter --version 2>/dev/null | head -1
ls -d "/Applications/Google Chrome.app" >/dev/null 2>&1 && echo 'Chrome ok' || echo 'Chrome MISSING'
case ":$PATH:" in *":$HOME/.pub-cache/bin:"*) echo 'pub-cache/bin on PATH';; *) echo 'pub-cache/bin NOT on PATH';; esac
git config --get core.hooksPath || echo 'git hooks NOT installed'
git submodule status
```

Report it as a short table, then say what you are about to install.

## Step 2 — install what is missing

**Flutter must be exactly 3.44.2.** `brew install --cask flutter` gives whatever is current and
nothing in this repo will stop you: `pubspec.lock` only pins `flutter: ">=3.44.0"`, so a newer SDK
resolves fine and the mismatch surfaces much later as golden diffs or new analyzer findings. The
version is *enforced* only in `Dockerfile` (`ARG FLUTTER_VERSION`) and three workflow files.

```bash
git clone --branch 3.44.2 --depth 1 https://github.com/flutter/flutter.git "$HOME/flutter-3.44.2"
export PATH="$HOME/flutter-3.44.2/bin:$HOME/.pub-cache/bin:$PATH"
flutter --version
```

Expect `Flutter 3.44.2 • channel [user-branch] • … • Tools • Dart 3.12.x`. **`[user-branch]` is
correct, not a failure**: 3.44.2 is a tag, so the clone sits on a detached HEAD and Flutter will not
name a channel it does not recognise. The Dockerfile pins the SDK exactly the same way. Never run
`flutter channel stable` or `flutter upgrade` in this SDK — either moves you off 3.44.2, which is
the whole point of installing it this way.

Add that `export PATH=...` line to `~/.zshrc`; both directories matter. `~/.pub-cache/bin` is not on
a stock macOS PATH and the committed `.mcp.json` names `flutter_skill` by bare name, so without it
that MCP server never starts.

`~/.zshrc` reaches interactive terminals only. The pre-commit hook shells out to `dart`, and a macOS
GUI git client (Tower, Fork, GitHub Desktop, VS Code's Source Control panel) starts with the system
PATH and will fail every commit with `dart: command not found` and an otherwise empty hook failure.
**Commit from the terminal**, or put the same PATH somewhere the GUI can see it.

```bash
brew install jq                        # NOT cosmetic, see below
brew install --cask google-chrome      # Flutter hard-codes /Applications/Google Chrome.app
brew install node                      # only if you want the agent harness in step 7
```

`jq` earns its line: the committed `.claude/settings.json` PostToolUse hook is gated on
`command -v jq >/dev/null 2>&1 || exit 0`. Without jq the whole hook exits silently — the dart-style
reminder never fires **and** edited `.dart` files stop being run through `dart format`, so the first
sign of trouble is the format gate rejecting a commit you thought was clean.

**Do not install Xcode, CocoaPods or Android Studio on day one.** All six platform folders exist in
the tree, but what ships and what is tested is **web**. Ignore `flutter doctor` complaining about
the iOS and Android toolchains.

## Step 3 — run the setup script

```bash
bash clean_setup.sh
```

It is idempotent and does all of it: `git submodule update --init --recursive` → `flutter clean` →
`flutter pub get` → `git config core.hooksPath .githooks` → `dart run tool/gen_config.dart dev` →
`dart run slang` → `dart run build_runner build --delete-conflicting-outputs` →
`git checkout -- lib/app_config.dart`.

Why the order is not negotiable:

- `packages/dartchess` is **both** a submodule and a path `dependency_overrides` entry, so
  `flutter pub get` cannot resolve anything until the submodule is there. The submodule is public
  over HTTPS, so it needs no push rights.
- Generated code is **100 % gitignored** — 187 `*.g.dart`, 108 `*.freezed.dart`,
  41 `*.auto_mappr.dart`, plus the slang output. A fresh clone has none of it.
- `dart run slang` is a **CLI** step. There is no `slang_build_runner` in the pubspec, so
  build_runner will not generate i18n — and 575 files import the slang output (344 in `lib/`,
  231 in `test/`, which is where you will meet it first).
- `tool/gen_config.dart` rewrites the **tracked** `lib/app_config.dart` with unformatted generator
  output. The final `git checkout --` undoes it; nothing else does.

`build_runner` is the long step. Expect minutes.

## Step 4 — prove both gates pass

```bash
dart format --output=none --set-exit-if-changed lib test tool packages/pc2e_responsive packages/pc2e_ui_kit
tool/check_feature_boundaries.sh
```

Those two commands **are** the pre-commit hook, in that order — no model, no network, no GPU, about
nine seconds together. Expect `Formatted 2247 files (0 changed)` in ~4 s and
`✓ feature boundaries OK — no cross-feature presentation imports.` in ~5 s.

Both read the **working tree**, not the index. So they can be run with nothing staged — and so an
unformatted file belonging to someone else blocks your commit too.

Then three checks that the hook does not do:

```bash
git config --get core.hooksPath     # must print .githooks — otherwise no gate is running at all
git status --porcelain              # must print NOTHING
flutter analyze                     # No issues found!
```

A ` M lib/app_config.dart` in `git status` means the restore did not run —
`git checkout -- lib/app_config.dart`. Hundreds of `uri_has_not_been_generated` from
`flutter analyze` means slang did not run.

## Step 5 — run the suite

```bash
flutter test --exclude-tags golden                    # ~3480 tests, about 75 s, FROM THE REPO ROOT
flutter test --tags golden                            # separately — see below
cd packages/pc2e_responsive && flutter test && cd -   # 28 tests a root run never reaches
```

The suite is quick; just run it. (CI budgets 45 minutes, but that is the whole job — pub get, slang,
build_runner and analyze included.) `flutter test --tags game-rules` exists as a named contract step
rather than as a time saving: 300 tests in about 70 s against the full suite's 75.

Three things that each look like a broken setup and are not:

- **The goldens were rasterised on Linux at DPR 1** (`dart_test.yaml`). On a Mac they may diff.
  Run them separately so a font-rasterisation difference does not contaminate your first impression,
  and **never** regenerate them with `--update-goldens` on macOS — CI rasterises on ubuntu-24.04 and
  you would make them red for everyone. If they do diff, say so to the other developer.
- **A root `flutter test` does not descend into pub workspace members.** `packages/pc2e_responsive`
  needs its own run. `packages/pc2e_ui_kit` has no `test/`.
- **Run it from the repo root.** From a subdirectory `flutter test` stops with
  `Test directory "test" not found.` before a single test runs.

## Step 6 — run the app (optional, needs the backend)

```bash
dart run tool/gen_config.dart dev && git checkout -- lib/app_config.dart
flutter run -d chrome --dart-define-from-file=config.json
```

The `--dart-define-from-file` is required. Without it you get a dark screen reading *"The server
base URL (baseUrl) is empty…"* — that is a deliberate guard added after EG-369, not a setup failure.
The dev flavour points at `http://localhost:8080`, which is the **backend** repo's job to provide.

The VS Code launch profiles are a separate matter: copy `.vscode/settings.json.example` to
`.vscode/settings.json` (the real one is gitignored, it holds a per-machine LAN hostname), and note
that five profiles want `./.certs/lan.pem`, which `clean_setup.sh` never creates — if you want them,
`brew install mkcert nss` then `dart run tool/gen_lan_cert.dart <your-lan-host>`. Two tasks in the
tracked `.vscode/tasks.json` are Linux-only — "Free web dev server port" (`ss`, `/proc`) and "Open
web HTTP/2 on ready" (`setsid`, `xdg-open`), which also takes out the composite that depends on
them. On macOS use the terminal command above instead.

## Step 7 — the agent harness (optional but recommended)

```bash
bash tool/setup_agent.sh --check     # reports gaps, installs nothing, exits 1 while anything is missing
bash tool/setup_agent.sh             # installs them
bash tool/setup_agent.sh --check     # re-check: a plain run exits 0 even when items are still missing
codegraph init .                     # the per-machine index; the scripts never do this for you
```

It is deliberately **not** part of `clean_setup.sh` — it talks to npm, the plugin marketplace and
the network, and a build must not. Its missing-`jq` hint prints `dnf install jq / apt install jq`;
on macOS that is `brew install jq`.

Afterwards confirm the two MCP servers can actually start — both are named by bare name in the
committed `.mcp.json`:

```bash
for b in codegraph flutter_skill; do printf '%-13s ' "$b"; command -v "$b" || echo '— MISSING'; done
```

Anything MISSING is a server that will fail in Claude Code. `flutter_skill` lives in
`~/.pub-cache/bin`; `codegraph`'s real binary may be under `~/.codegraph/versions/*/bin` or
`$(npm prefix -g)/bin`, neither of which is on a stock macOS PATH. Fix PATH in `~/.zshrc` and start
a new terminal — an already-spawned MCP server keeps the old environment.

Never run `codegraph install` or `claude mcp add` for these two. The committed `.mcp.json` is the
whole configuration; a second registration duplicates the server, and `flutter_skill` holds a
single-instance lock, so the duplicate's tools vanish with `CONNECTION_CLOSED`.

If `npm i -g` fails with `EACCES`, do not `sudo`. Check `npm prefix -g`: `/usr/local` means node came
from the nodejs.org installer — either reinstall node via Homebrew or
`npm config set prefix ~/.npm-global` and put `~/.npm-global/bin` on PATH.

## Step 8 — the other repository

This is the client half. The Kotlin backend is a **separate repository** and the two live side by
side:

```bash
cd .. && git clone git@github.com:playchess2earn-com/playchess2earn-back.git
```

The directory name matters: it has no `settings.gradle`, so the folder name becomes the Gradle
project name and the boot jar's filename, and `tool/e2e_web.sh` looks for the backend at
`../playchess2earn-back`. Then open Claude Code there and run its own `/onboard`.

## Ask the developer for these — they are not in git and never will be

- The **`design/` bundle**: 79 MB of mockups, gitignored, and the input the committed
  `.claude/skills/progress` skill scores the app against. Without it no layout can be judged against
  the design.
- **Firebase web values** for `web/firebase-config.js` (template: `web/firebase-config.example.js`).
  Optional — without them web push is simply off.
- A **Jira account** on `e2e4.atlassian.net` with write access to project **EG**. The Atlassian
  plugin installs but authenticates per person.
- **Which EG ticket to claim first**, and whether `master` is green right now. There is no CI badge
  to look at — see below.

## Before the first commit

**CI does not run.** GitHub Actions has been dead in both repos since 2026-10-23 on an org billing
failure. Every push still creates workflow runs and every one goes red in 4–11 seconds with *"The
job was not started because recent account payments have failed…"*. Neither trunk is
branch-protected, so the red blocks nothing — and it is not your code. The **only** gates are the
local pre-commit hook and the suites you run by hand, so `--no-verify` is not skipping a formality,
it is skipping everything.

**After every pull that touches `lib/`**: `dart run slang && dart run build_runner build --delete-conflicting-outputs`.
A stale generated tree looks like hundreds of unrelated compile errors.

Everything else about committing here — trunk discipline, claiming the ticket before the first edit,
staging by path, the commit-message shape — is in CLAUDE.md, which you read in step 0. Run
`git log -5 --format='%s'` before writing the first one.

## Symptoms — read this before debugging

| What you see | What it actually is |
|---|---|
| `Because playchess2earn depends on dartchess from path which doesn't exist` | The submodule was never initialised. `git submodule update --init --recursive`. |
| Hundreds of `Target of URI hasn't been generated: … i18n/translations.g.dart` | `dart run slang` did not run. build_runner will not fix it. |
| `flutter --version` says `channel [user-branch]` | Correct. A tag clone is a detached HEAD. Do **not** run `flutter channel stable` or `flutter upgrade`. |
| The pre-commit hook fails naming `lib/app_config.dart`, which you never opened | `gen_config.dart` rewrote it unformatted. `git checkout -- lib/app_config.dart`. |
| Up to four pixel-golden failures in `test/goldens/` | Linux-rasterised goldens on a Mac. Use `--exclude-tags golden`; never `--update-goldens` here. |
| `Test directory "test" not found.` | You ran `flutter test` from a subdirectory. Run it from the repo root. |
| A dark screen: *"The server base URL (baseUrl) is empty…"* | Missing `--dart-define-from-file=config.json`. Deliberate guard, not a failure. |
| `No supported devices found with name or id matching 'chrome'` — or from `flutter doctor`, `Cannot find Chrome. Try setting CHROME_EXECUTABLE to a Chrome executable.` | Flutter hard-codes `/Applications/Google Chrome.app/Contents/MacOS/Google Chrome`. Install it or export `CHROME_EXECUTABLE`. |
| `dart: command not found` from the hook, on a commit made in a GUI git client | `~/.zshrc` is not read by GUI apps. Commit from the terminal. |
| The format gate names a file you never touched | Both gates read the whole working tree, not the index. Format the tree, or use a `git worktree`. |
| The dart-style reminder never appears, and your edits are no longer auto-formatted | `jq` is missing; the PostToolUse hook exits 0 silently. `brew install jq`. |
| `realpath: illegal option -- m` from `tool/e2e_web.sh`, then `stat: illegal option -- c`, then `mapfile: command not found` | That script is Linux-only today: GNU `realpath -m`, GNU `stat -c`, `/proc/meminfo` and bash-4 `mapfile`. Not a day-one concern, and `brew install bash coreutils` is not enough — you would also need `$(brew --prefix coreutils)/libexec/gnubin` ahead of `/usr/bin`, and `/proc/meminfo` has no macOS equivalent at all. Run E2E on Linux or in Docker. |
| The two root `dartchess_*.patch` files look like a setup step | They are historical; nothing in the repo applies them. The submodule is pinned to `a720e046 "Ported to BigInt"`, which carries the BigInt rework and supersedes the older `dartchess_web_compat.patch`. Apply neither. |

## Finish

Report: what you installed, what each gate printed, whether the suite was green (and whether the
goldens diffed on this machine), what is still missing, and exactly what you need from the
developer. Then stop — do not start a ticket in the same session.
