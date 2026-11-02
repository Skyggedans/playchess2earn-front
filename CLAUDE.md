# playchess2earn — Flutter client

Flutter **3.44.2** / Dart 3.12, trunk-based on `master`, remote `gitlab.com/playchess2earn/playchess2earn-front`. The Kotlin backend is a separate repo (`playchess2earn-back`, branch `main`). ~1700 Dart files in `lib/`, 472 test files in `test/`.

## Before you write Dart

- **Read `.claude/skills/dart-style/SKILL.md` before the first `.dart` edit of every session.** It is the house style — vertical spacing, enum dot-shorthands, sorted imports, widget classes over `_build*` helpers, `HookWidget` over `StatefulWidget`, `this._field` formals, functional iteration, no hand-built `TextStyle`. Do not work from memory of it; it changes.
- Run the CI format command before staging — it is CI's **first** step and nothing after it runs: `dart format --output=none --set-exit-if-changed lib test tool packages/pc2e_responsive packages/pc2e_ui_kit` (~4 s over the whole tree).
- `flutter analyze` must be clean: `strict-casts`, `strict-inference` and `strict-raw-types` are on. `packages/dartchess` (our fork, a submodule) and the vendored `packages/flutter_context_dtx` are excluded — fix findings there in their own repos.
- **Generated code is gitignored** (`*.g.dart`, `*.freezed.dart`, `*.auto_mappr.dart`, `lib/i18n/translations*.g.dart`). After every pull that touches `lib/`: `dart run slang && dart run build_runner build --delete-conflicting-outputs`. A stale generated tree shows up as hundreds of unrelated compile errors.

## Setup

- `bash clean_setup.sh` is the whole of it, and it is safe to re-run: submodule init, clean, pub get, **`git config core.hooksPath .githooks`** (nothing else sets it, and a fresh clone has no hooks until it runs), gen_config, slang, build_runner.
- `packages/dartchess` is a submodule *and* a `dependency_overrides` path, so `flutter pub get` fails outright until it is initialised — that is why the script does it first.
- `dart run tool/gen_config.dart dev|prod` rewrites the **tracked** `lib/app_config.dart` with unformatted generator output on every launch. `clean_setup.sh` restores it for you; after a manual run do `git checkout -- lib/app_config.dart` yourself, or the next commit fails the format gate.
- `pubspec.lock` is tracked and CI resolves with `--enforce-lockfile`; a dependency change commits the lockfile in the same commit.
- The Flutter version is hardcoded in `Dockerfile` and `ci/Dockerfile` (`ARG FLUTTER_VERSION` in both). Run 3.44.2 locally and change the two together.

## The agent harness

- `bash tool/setup_agent.sh` installs what an agent needs here, and `--check` reports it without installing. It is deliberately **not** part of `clean_setup.sh`: it talks to npm, to the plugin marketplace and to the network, and a build must not.
- **Skills**: `flutter-skill` (`ai-dashboad/flutter-skill`) and `find-skills`, installed globally through the `skills` CLI — the agent id is **`claude-code`**, and a plain `claude` is refused with "Invalid agents". The two project skills, `.claude/skills/dart-style` and `.claude/skills/progress`, are committed instead; the `PostToolUse` hook in `.claude/settings.json` points the agent at dart-style by path on every `.dart` edit.
- **Plugins** (all from `claude-plugins-official`): `superpowers` — the process skills the house workflow is built on, and the reason an agent here brainstorms before building and writes a failing test first; `remember`; `atlassian` for Jira and Confluence; `playwright` and `chrome-devtools-mcp` for the browser passes.
- **MCP**: `.mcp.json` is committed, so a fresh clone sees `codegraph` and `flutter-skill` and Claude Code asks once whether to trust them. `flutter_skill` comes from `flutter pub global activate flutter_skill` and is named bare in that file, so **`~/.pub-cache/bin` has to be on PATH** or the server never starts. `codegraph` is `npm i -g @colbymchenry/codegraph`; the `.codegraph/` index is per-machine and building it is your decision (`codegraph init .`).
- The interaction tools (tap, screenshot, widget tree) additionally need the SDK inside the running app — `flutter pub add flutter_skill` plus `if (kDebugMode) FlutterSkillBinding.ensureInitialized();` before `runApp`. It is a regular dependency, so add it deliberately, say so, and keep it out of the commit unless we agree otherwise.
- Not installed by the script and not shared: anything that authenticates per person (the Jira login, Telegram, Figma, Firebase), your model and effort settings, your permission allow-list, and `rtk`. `--extras` installs the public optional half and prints the one user-scope hook rtk needs rather than editing your settings for you.

## The pre-commit hook

- `.githooks/pre-commit` runs two deterministic checks and nothing else: the `dart format` gate above and `tool/check_feature_boundaries.sh` (~5 s, pure bash). No LLM, no network, no GPU — it works on any machine.
- `tool/check_feature_boundaries.sh` is dependency-free bash; run it yourself at any point for the fast signal, before you have anything staged.
- **Never `git commit --no-verify`.** It skips the whole hook; habitual bypassing once let 12 cross-feature imports pile up while the boundaries workflow stayed red for a month.

## Architecture

- `lib/src/{app,core,features}`. `app/` is the go_router tree only. `core/` is app-wide infrastructure (theme, network, storage, chess, seo, widgets, `e2e_keys.dart`). Everything else is a feature slice.
- A slice is `domain/ application/ data/ presentation/ integration/` (+ `i18n/`). Flow: **presentation → notifier/controller → use case → repository → data source.** A use case wraps a *repository*, never a controller; a pure UI operation on a controller is just a controller method.
- **A feature's `presentation/` is private.** Nothing outside `features/<X>` — other features, `app/`, `core/` — may import it. Publish through the `integration/` barrels: `widgets.dart`, `pages.dart`, `providers.dart`, `extensions.dart`, and `*_adapter.dart` for cross-feature adapter functions (never a generic `actions.dart`). This is exactly what the hook enforces.
- Shared code goes to `features/shared/` (session, current user, common wire models) or `core/`. UI primitives live in the workspace packages `packages/pc2e_ui_kit` (widgets, `AppText` tokens) and `packages/pc2e_responsive` (`Breakpoints`, `AdaptiveColumns`, fluid sizing).
- Inside `presentation/`: `*_page.dart` → `pages/`, `*_dialog.dart` → `dialogs/`, page sections → `blocks/`, everything else → `widgets/`.
- Entities and wire models are Freezed; model↔entity conversion is **auto_mappr**, never a hand-written mapper. An enum's name ends in the noun it enumerates (`GameModelStatus`, not `GameStatusModel`).
- Exactly one theme, `core/theme/dark_theme.dart`. Never wrap a subtree in a local `Theme`, and never build a `TextStyle` from scratch — start from an `AppText.*` token and `copyWith` the deltas.

## Traps

- riverpod_generator strips the suffix: `class FooNotifier` generates **`fooProvider`**.
- Never capture a notifier tear-off at build time (`onTap: ref.read(p.notifier).x`) — `@riverpod` is autoDispose and the captured instance is dead before the tap. Write `onTap: () => ref.read(p.notifier).x()`.
- A use-case provider must **`ref.watch`** its repository, not `ref.read`: with `read` the autoDispose repo loses its listener and cancels the in-flight request or STOMP subscription mid-operation.
- Authenticated calls go through `authorizedDioProvider`; the plain `dioProvider` sends **no** token, and only signup / email-confirm / password-reset belong on it.
- i18n is slang through its **CLI**: edit the `*_en.i18n.json` beside the feature, then `dart run slang`. build_runner does not generate it. `case` is a Dart keyword and yields a broken getter.
- `go_router` keeps the old URL on an imperative `push()` (`optionURLReflectsImperativeAPIs` is false). Assert the dialog widget, not the address bar, and never "fix" a modal route by switching it to `go()`.
- An inline `showDialog` must pop **its builder's** context; the page's context resolves to the shell navigator and pops the page instead.
- A hover-only reveal must be gated on `useHasHover()` (`core/utils/hooks.dart`), called unconditionally — touch never fires `onEnter`, so the control is otherwise unreachable.
- A childless `ColoredBox` in a `Row` is zero-height; segmented bars need `crossAxisAlignment: .stretch`.
- "It rendered without throwing" is not "it is visible" — assert sizes. `MainScaffold`'s title is a `FittedBox(scaleDown)`, so nothing ever overflows; measure the drawn `BrandPawn` across a width sweep.
- `tester.getRect` is scaled window pixels, `tester.getSize` is logical (`GlobalUiScale.factor` 1.2). Never mix them in one expectation, nor in a gap computed from a measured rect.
- Widget tests: the Ahem test font is ~2× the product font's width, so prefer flex shares over measured width constants; asset/font I/O only in `setUpAll` (`test/support/bundled_fonts.dart`), never inside `testWidgets`, where it hangs forever; a second `pumpWidget` into one `ProviderScope` keeps the first overrides (`key: UniqueKey()`); after `invalidate` pump `const Duration(milliseconds: 16)`, not zero; the test platform is forced to Android — use `variant:`, never `debugDefaultTargetPlatformOverride`.
- A fake behind a provider *read* must fail persistently: Riverpod 3 retries a rejected provider, so a one-shot failure settles into `AsyncData` and the error-branch test asserts the happy UI.
- Never add an in-app "Back to X" link, even when the mockup has one — back is the browser button and the AppBar arrow.

## Tests

- Write tests for every task; `test/` mirrors `lib/src/`.
- `flutter test`; `flutter test --tags game-rules` runs the contract alone in seconds; goldens carry the `golden` tag and rasterise on Linux at DPR 1.
- A root `flutter test` does **not** descend into workspace members — run it inside `packages/pc2e_responsive` as well.
- Patrol web E2E lives in `patrol_test/` (outside `test/`, so `flutter test` ignores it) and runs through `tool/e2e_web.sh`; the `// e2e-needs: …` header declares the fixtures a test needs. Anything Patrol drives needs a key from `lib/src/core/e2e_keys.dart`.

## Cross-repo

- `docs/game-rules.md` exists in both repos with the same 98 `GR-<AREA>-<nn>` ids; **the backend owns the wording and allocates a new id in its copy first.** A new or changed rule = the row in both copies, `@GameRule("GR-…")` on the back test, and the `GR-…: ` name prefix + `@Tags(['game-rules'])` + `library;` on the front file — one commit, one id, one test per repo.
- **STOMP destinations are a server allow-list.** Subscribing to a topic the back has not allow-listed returns an ERROR frame that closes the whole socket, and the client then reconnect-loops. The back change (the matcher plus its row in `WebSocketMessageAuthorizationTest`) ships *and is deployed* before the front subscribes.
- Deploy order is decided per ticket and written in it — sometimes the client ships first, when a new server state the old client cannot read is coming. Read the ticket; do not assume back-first.

## Commits and Jira

- `type(scope): <one English sentence, present tense, lowercase start, saying what is now true> (EG-NNN)`. Long subjects are normal (~170 chars); bodies are essentially never used. Scopes are this repo's own — `tournaments` here, where the back writes `tournament`.
- `fix(game): the player strips around the board now follow the round the board shows, so reviewing an earlier round of a finished series puts the viewer's seat under their own pieces and marks the winner of that round … (EG-569)`
- `test(sponsor): a cash claim the server did not credit, as with brand money off, must show no balance toast while the row still turns paid (EG-597)`
- A RED `test(scope): … must …` commit lands immediately before the `fix(…)`/`feat(…)` that greens it.
- **Never add a `Co-Authored-By:` trailer.**
- Stage by explicit path. Never `git add -A` or `git add .` — the tree also holds generated files and the other developer's work in progress.
- Jira project **EG** (site `e2e4.atlassian.net`), **English only** in summary, description and comments. Epics: Игра EG-4, Лобби EG-3, Турниры EG-5, Кошелек EG-7, General UI EG-44 (cross-cutting shell/theme/shared UI), Tooling EG-49, Puzzles EG-156, Sponsorship EG-257.
- Closing a ticket: assign it to yourself, transition to **Done** (id 41 — its category is yellow; the green one is "Ready to deply"), and put commit **links** (`https://gitlab.com/playchess2earn/playchess2earn-front/-/commit/<sha>`) in the description.

## Two developers, one trunk

- **Claim the EG ticket before the first edit** — assignee + In Progress. There are no feature branches, so the ticket is the only lock there is.
- Commit straight to `master`, one coherent change at a time, with the suite green before the push.
- **The pusher owns a red trunk.** If your push breaks `master`, fix or revert it at once; the other developer is pulling into it.
- Sharing one checkout: never `git add` while the other session's commit is running, and agree which files and line ranges each of you owns. A `git worktree` is cheaper than that coordination.

## Not in this repo — ask the owner

- `design/` — 79 MB of mockups, gitignored, and the input the tracked `.claude/skills/progress/SKILL.md` scores the app against. The responsive source of truth is the mockup CSS (`design/homepage.css`, `design/game-improved/styles.css`), not the two "Responsive" HTML harnesses. Without the bundle you cannot judge a layout against the design.
- Secrets and environment: `config.json` / `lib/config.json` are generated and ignored, as are `web/firebase-config.js` and the `.certs/` material.
- The prod host, the deploy stand, and the backend fixtures the E2E stack seeds.
- CI is GitLab CI (`.gitlab-ci.yml`) on a self-hosted runner, a developer's workstation (the back repo's `deploy/gitlab-runner/README.md`): `master` only, and only while that machine is on — a pipeline nobody picks up within the hour is dropped. The local format and boundary checks stay the gates you can count on. GitHub Actions died on 2026-10-23 (org billing) and the repos moved to GitLab with EG-689.
