# SEO for playchess2earn — design

**Date:** 2026-07-14
**Status:** Approved (design) — pending implementation plan

## Context

playchess2earn is a Flutter **web** app (chess play-to-earn) served as a static
SPA behind nginx, with a Spring Boot / Kotlin (Modulith) backend exposing a JSON
REST API. Today the app is effectively invisible to search engines and social
scrapers, and we want it discoverable.

Two things make this hard, and they shape the whole design:

1. **Canvas rendering.** The web build uses the default renderer
   (CanvasKit/skwasm) — everything paints into `<canvas>`, so the DOM contains
   **no crawlable text**. Flutter's HTML renderer (which put text in the DOM)
   was **removed in Flutter 3.29+**, so "switch the renderer" is not available.
2. **Social scrapers don't run JS.** Telegram/X/Facebook/Discord read raw HTML.
   Meta tags we set from Dart on route change are invisible to them. Reliable
   cards + indexable content therefore require **server-rendered HTML**.

### Goal

Approved scope is **both**: (a) marketing/acquisition — brand + a landing that
ranks, good social cards; and (b) long-tail indexable content — player profiles
(`/@nickname`) and games (`/:id`), like lichess. Implemented in phases.

### Chosen mechanism

For the server-rendered HTML we serve an **SEO shell from the Spring backend**
(chosen over bot-only dynamic rendering and a separate SSG site). Rationale: the
data already lives in the backend; no extra infra (no headless Chrome); no
User-Agent sniffing, so **no cloaking** — the same HTML goes to users and bots.

## Current baseline (as found)

- Build: `flutter build web` with **no `--web-renderer`** → default canvas
  ([Dockerfile](../../../Dockerfile)). Path-based URLs, no `#`
  (`usePathUrlStrategy` in [lib/src/core/utils/platform_web.dart](../../../lib/src/core/utils/platform_web.dart)).
- [web/index.html](../../../web/index.html): stock template — `<title>playchess2earn</title>`,
  `description="A new Flutter project."`, **zero** OG/Twitter/canonical/JSON-LD.
  Title set once app-wide via `onGenerateTitle` ([lib/main.dart:113](../../../lib/main.dart#L113)); **no per-route meta**.
- No `robots.txt`, no `sitemap.xml`, no prerender/SSR anywhere.
- Serving: nginx serves `build/web`, SPA fallback to `/index.html`
  ([nginx.conf](../../../nginx.conf)); backend is separate, pure JSON REST.
- Single locale (`en`) — no hreflang concern.
- Public, indexable candidate routes: `/` (home), `/players` (leaderboard),
  `/@:nickname` (+ `/:tab`) (public profile, explicitly kept open in the router
  guard), `/:id` (game). Design mockups exist as static HTML in `design/`
  (`Landing.html`, etc.) — not wired into the build.

## Architecture

### 1. Request routing (nginx)

nginx stops being a plain static server and splits traffic by request type:

| Request | Destination | Response |
|---|---|---|
| Assets (`*.js`, `*.wasm`, `/assets/*`, `flutter_bootstrap.js`, `favicon.*`, `manifest.json`, …) | static `build/web` | unchanged, cached |
| HTML document (`Accept: text/html`) on an **indexable** route: `/`, `/players`, `/@nick`, `/@nick/:tab`, `/:id` | `proxy_pass` → **Spring SEO controller** | `index.html` with per-entity meta + hidden content |
| Other HTML routes (`/signin`, `/settings`, `/@me`, `/add-funds`, …) | static / backend | plain `index.html` + `robots: noindex` |

The backend uses the **built `index.html` as its template** (mounted read-only
from the web build via a shared docker-compose volume) so asset hashes and
`flutter_bootstrap.js` always come from the current Flutter build. The controller
injects into `<head>` and a body content slot, then returns it; Flutter boots
normally on top. Template is cached in memory, re-read on deploy.

### 2. Backend: new `seo` Modulith module

- HTTP controller returning `text/html`.
- Reads data through **read-ports** into the user/game modules — `SeoUserPort`
  (nickname → profile summary), `SeoGamePort` (id → game summary + PGN) —
  implemented as adapters inside those modules, to avoid a Modulith cycle
  (port + adapter pattern; see the modulith-cycle memory).
- Per route, builds:
  - `<title>`, `<meta name=description>`, `<link rel=canonical>`, `robots`
  - **Open Graph**: `og:title`, `og:description`, `og:image`, `og:url`,
    `og:type`, `og:site_name`
  - **Twitter Card**: `summary_large_image`
  - **JSON-LD**: `Organization` + `WebSite` on `/`; `ProfilePage`/`Person` on a
    profile; a chess-game structured block on a game
  - a **hidden crawlable block** `<div id="seo-content">`: `<h1>`, profile text
    (nickname, rating, bio, recent games), game PGN moves, and **internal links**
    to related pages. Flutter ignores/removes it on boot (progressive
    enhancement — served to everyone, so no cloaking).
- Unknown nickname / game id → honest **HTTP 404** (avoid soft-404s).
- Aggressive per-nickname / per-game HTML cache with invalidation on entity
  change (be careful with cache desync — see the games_cache memory).

### 3. Backend: discovery

- `GET /sitemap.xml` (sitemap index) + `/sitemap-profiles.xml`,
  `/sitemap-games.xml`, paginated at 50k URLs/file, generated from the DB with a
  TTL cache.
- `GET /robots.txt` → allow indexable, disallow private routes, link the sitemap.

### 4. Frontend

- Rewrite `<head>` in [web/index.html](../../../web/index.html): real
  title/description, OG, Twitter, canonical, `theme-color`, JSON-LD
  (Organization+WebSite). Fix [web/manifest.json](../../../web/manifest.json)
  (name/description/theme). Add default OG image `web/og-default.png` (1200×630).
- Add static `web/robots.txt` (Phase 1 baseline; superseded by the backend
  dynamic robots/sitemap in Phase 3).
- **In-app meta service** (`lib/src/core/seo/`, `package:web`, conditional import
  with a non-web stub — sibling to
  [platform_web.dart](../../../lib/src/core/utils/platform_web.dart)): on each
  go_router route change, update `document.title` / description / canonical / OG.
  Needed for client-side SPA navigation after first load (the backend shell only
  covers first paint and no-JS scrapers). Hook via a `NavigatorObserver` or
  go_router listener in [lib/src/app/router](../../../lib/src/app/router).

## Indexation policy (tunable)

- **Profiles:** all public profiles indexed.
- **Games:** only **finished, rated** games indexed; others get `noindex` and are
  excluded from the sitemap — avoids millions of low-value URLs diluting crawl
  budget.
- Private routes (`/settings`, `/@me`, auth pages, `/add-funds`) → `noindex`.

## Phases

1. **Frontend base** (fast, isolated, ships value alone): `index.html` head +
   `manifest.json` + `og-default.png` + `robots.txt` + in-app meta service. →
   brand indexed, decent social card for `/`, per-route browser title.
2. **Backend SEO shell** (the core): nginx html→Spring routing; `seo` module +
   read-ports; per-route meta + hidden content for `/`, `/players`, `/@nick`,
   `/:id`; proper 404s. → dynamic pages indexable + social cards on
   profiles/games.
3. **Discovery**: dynamic sitemap(s) + robots from the backend, JSON-LD polish,
   internal linking in the hidden content, Search Console setup. (Later nicety:
   generated board-thumbnail OG images per game.)

## Verification

- **Phase 1:** `curl` the built `index.html`; validate the card with an OG
  validator; Lighthouse SEO audit (chrome-devtools MCP); confirm `document.title`
  changes on client-side navigation.
- **Phase 2:** `curl -A "Twitterbot" https://host/@nick` and a plain `curl` →
  assert `<title>`, `og:*`, and the hidden content are present; `curl` a bad
  nickname → HTTP 404; confirm real users still get a working Flutter app; Google
  Rich Results Test / URL Inspection.
- **Phase 3:** fetch `/sitemap.xml` → valid XML, URL counts match the DB;
  `robots.txt` reachable; submit to Search Console.

## Risks & notes

- **Cloaking/duplicate content:** the hidden block must match what the app shows;
  serving identical HTML to users and bots keeps us compliant. Avoid divergence.
- **Template coupling:** the backend must read an `index.html` in sync with the
  Flutter build (shared volume); a stale template breaks asset loading.
- **Crawl budget / index bloat:** mitigated by the games indexation policy above.
- **Cache invalidation:** SEO HTML cache must evict on profile/game change; a
  desync serves stale meta (cf. games_cache regression).
- **Performance:** the SEO controller adds a DB read per HTML document request;
  cache aggressively.
