---
name: progress
description: Compute per-screen implementation progress of the Flutter app (master branch) against the design mockups catalogued in design/map-data.jsx. Use when asked for a progress report, "сколько сделано", "% реализации", "прогресс по экранам", or when triggered via the Telegram bot. Scores each screen on three axes (UI / real-data / logic-states) plus a separate backend-readiness %, rolls up per design zone and overall, and emits a Russian markdown report. Supports arguments: no args = full overview; `menu` = print the selectable zone/screen catalog; `<zone|screen>` = focused analysis of one target; `<target> deep` = deep per-screen dive with state-by-state verification and a file-referenced gap list.
---

# /progress — Implementation Progress vs Design

Measure how much of the product is built by comparing the current codebase
(branch `master`) against the design mockups. The design is treated as **100%
of intended functionality**; this skill estimates the percentage each screen is
implemented relative to its mockup.

The output report MUST be in **Russian** (the design map and the audience are
Russian). These instructions are the methodology — follow them every run so the
result is consistent whether invoked by hand, from the Telegram bot, or from a
schedule.

## Modes & arguments

Parse `$ARGUMENTS` (the text after `/progress`). Dispatch:

- **(empty)** — full overview of ALL zones, as in "Procedure" / "Report format"
  below. Fan out one `Explore` agent per zone.
- **`menu`** — do NOT analyze. Print the selectable catalog (see "Menu" below)
  and stop. This is the entry point over the Telegram bot: the user picks a
  zone/screen, then sends `/progress <target>` (or, from the bot, just the
  number/name — interpret it as the matching target).
- **`<target>`** — focused analysis of ONE zone or ONE screen. `<target>` is a
  zone id (`access home game bets puzzles wallet tour profile sponsor system`)
  or a screen id (e.g. `game-live`, `deposit`, `referrals`). Resolve fuzzy/RU
  input to an id (e.g. "игра"→`game`, "кошелёк"→`wallet`). Score only that
  target's screen(s); skip the rest. Use 1–2 Explore agents (or read directly
  via CodeGraph for a single screen).
- **`<target> deep`** — DEEP dive on that target (see "Deep mode" below).

If `<target>` doesn't resolve, print the menu and ask which one.

## Menu

When asked for the menu, print this (RU names + the id to pass back). Keep it
compact — over the bot it must fit a message:

```
Выбери зону или экран для анализа — пришли `/progress <id>` (или `<id> deep`):

  access   — Вход и онбординг (landing · auth · onboard)
  home     — Главная и лобби (home · home-resp)
  game     — Игра и матчмейкинг (game-match · game-waiting · game-live · game-finished · …)
  bets     — Спектейт (watch · game-spectate)
  puzzles  — Пазлы за деньги
  wallet   — Кошелёк и платежи (deposit · withdraw · wallet-in-site)
  tour     — Турниры (tournaments · tour-create · tournament)
  profile  — Профиль и социальное (profile · notifications · settings · referrals · …)
  sponsor  — Спонсорство
  system   — Системное и состояния (errors · fairplay)

Полный обзор всех зон — просто `/progress`.
Глубокий разбор — добавь `deep`, напр. `/progress game-live deep`.
```

Derive the actual id/screen list from `design/map-data.jsx` at run time so the
menu never drifts from the catalog.

## Deep mode

For a single target, go deeper than the overview:

- Fan out **one `Explore` agent per SCREEN** of the target (not per zone).
- Each agent **opens that screen's mockup first** — `design/<file>` plus its
  `design/<stem>*.jsx` fragments — and enumerates what it contains before it
  looks at any Dart. Scoring from the catalog's `states[]` alone is the known
  failure; see "Ground truth".
- For each screen: verify the catalog's `states[]` against the code — present /
  partial / missing, each with a `file:line` — **and** everything else the
  mockup asks for that the catalog never named.
- Read full widget trees (the `presentation/blocks|widgets|pages`), the
  providers/datasources behind them, and the concrete backend
  controller/endpoint/STOMP topic each screen relies on (name them path:line).
- Produce, per screen: the 3-axis score AND a concrete **gap list** (what to
  build, with file references) — actionable enough to start a ticket. **Every
  gap cites both sides**: where the mockup asks for it (`design/…:line`) and
  where the code does not answer (`lib/…:line`). A gap without both is an
  opinion, and reads as one in the ticket it becomes.
- **Then check the claims before publishing.** One agent per screen, given the
  draft and told to attack it: open every `file:line` and confirm it says what
  the draft says; search for anything called `missing` under a different name
  before agreeing; delete any gap that is already closed. This pass is not
  optional — a previous run of this skill reported a gap that had been fixed
  hours earlier, and another claimed a screen could not render a state it
  plainly rendered. Both would have been caught here.
- Optionally run the app to observe the screen (see the `run`/`verify` skills)
  when behavior — not just presence — is in question. Mention if you did.

## Ground truth: the mockups themselves

**The mockup is what you score against. The catalog only tells you which
mockup.** Getting this backwards is the one failure this skill has actually
produced in the field, and it does not look like a mistake from the inside — see
the warning at the end of this section.

`design/map-data.jsx` is the index. Read it first, for the list. Structure:

- `M_AREAS[]` — product **zones**, each `{ id, title, screens[] }`.
- Each **screen**: `{ id, title, file, dev, personas, status, states[] }`.
  - `file` names the screen's mockup, e.g. `Players.html`. **Open it.** Its
    parts live beside it as `design/<stem>*.jsx` / `.css` — for `Players.html`
    that is `players.jsx`, `players-rows.jsx`, `players-rail.jsx`,
    `players-filters.jsx`, `players-data.jsx`. Glob them; do not assume the
    `.html` is the whole thing.
  - `dev`: `💻` web, `📱` mobile, `💻📱` both.
  - `status` / each `states[]` entry `[label, status]` where status is
    `done|part|none` — this describes **whether a MOCKUP exists**, NOT whether
    code implements it. Your job is the orthogonal question: *is it built?*
  - `states[]` is a **floor, not a checklist**: three or four labels standing in
    for a screen of several hundred lines. Every state present is the price of
    entry, not a high score. A screen whose every `states[]` entry is `present`
    can still be at 70 because half of its mockup was never mentioned in the
    catalog.
- Screen ids prefixed `gap-` are design-acknowledged gaps (no mockup). Report
  them as "макета нет" and skip scoring (or score 0 unless code exists anyway).

**The failure mode, stated so it can be recognised.** On 2026-08-27 this skill
scored the `players` screen at 97%. Its three catalog states — filters/search,
hover card, side panel — were all genuinely implemented, and the data came from
a real API. Nothing in that run was a lie. But `design/players-rail.jsx` asks
for a "Quick match" / "Top earners" rail that does not exist in `lib/` at all,
`players-rows.jsx` wants five sorts where the code has two and says so in its
own comment, and its column headers sort on click where the code's are static.
581 lines of mockup, scored through three labels. The re-run against the
mockups put the same unchanged code at 80%.

So: enumerate what the mockup contains — sections, controls, columns, rails,
sorts, empty/error copy — and check each against the code. `states[]` is where
you start, never where you stop.

## Scope (decided)

Per screen, score three axes, then a separate backend axis:

| Axis | Question | Weight in screen % |
|------|----------|--------------------|
| **UI / верстка** | Does the screen + its widgets exist and structurally resemble the mockup (sections, controls, layout)? | **40%** |
| **Данные** | Does the UI bind to **real** backend data (repository → API/STOMP) vs `mock`/`stub`/hardcoded fixtures? | **30%** |
| **Логика / состояния** | Are the `states[]` from the catalog implemented — flows, transitions, error/empty/edge states? | **30%** |

`screen% = round(0.4·UI + 0.3·Data + 0.3·Logic)`, each sub-score in 0–100.

**Anchors.** Without these the scores drift upward, because "it exists and it
works" is the easiest thing to see and the least of what is being asked:

- **100** — nothing in the mockup is unbuilt on this axis. Writing 100 obliges
  you to say, in the axis reason, that you looked for what is missing and found
  nothing. If you cannot write that sentence, it is not 100.
- **90–95** — everything substantial is there; what is missing is a refinement
  you can name.
- **75–85** — the screen does its job with real data and its main states, and
  several named pieces of the mockup are absent. **Most working screens live
  here.**
- **50–70** — the shape is there, a third or more of the mockup is not.
- **below 50** — a stub, a placeholder, or bound to fixtures.

A `Данные` score of 100 deserves particular suspicion: it means every figure,
list and label on the mockup is bound to something real, including the ones in
panels nobody has built yet. A run that puts 100 on most of a zone's screens has
almost certainly scored "is there a repository" instead of "is the mockup fed".

**Backend readiness** is scored **separately per design zone** (not folded into
screen %): does the supporting domain in the backend repo exist and expose the
endpoints/events the screens need? Report it as its own column so a screen on
mocks because "нет API" is explained rather than hidden.

## Отложенное и пересмотр макетов

**Отложенное.** Команда может решить, что часть нарисованного делается после
запуска. `design/map-data.jsx` при этом **не правится** — это эталон дизайнеров,
и тихо вычеркнутый пункт потом никто не вспомнит. Вместо этого прогон считает
две цифры:

- `overall` — от полного макета, как всегда (динамика сравнима с прошлыми замерами);
- `overallLaunch` — та же оценка, где пункты из списка отложенного не штрафуют.

Действующий список (согласован 2026-11-17): вход через Apple / X / Meta,
WalletConnect, сеть Polygon, TOTP 2FA, push кошелька, обозреватель дебютов,
три спонсорских размещения, live-управление турниром организатором. Каждый
пункт попадает в `deferred[]` с экранами, где он нарисован.

**Пересмотр макетов.** Каждый прогон собирает в `designReview[]` места, где
макет расходится с продуктом, и не так, что «не доделали»: сервер не отдаёт
нарисованное (цель гонки в очках, комиссия сети), команда решила иначе (две
колонки вместо трёх), макет противоречит правилу продукта (in-app «Back to X»),
или нарисованное неоднозначно. Каждый пункт — экран и `design/…:line`, что
нарисовано, что есть на самом деле, и предложение: поправить макет или завести
задачу на сервер. Это список для дизайнера, а не пробел в коде — в оценку он
не идёт, если расхождение принято. Пункты, уже записанные в закрытых тикетах
(«Server gaps», «caveats»), — главный источник: `git log` + описания тикетов.

## Zone → code mapping

Frontend: `lib/src/features/<feature>/` (layers: `presentation/ application/
domain/ data/ integration/ i18n/`).
Backend repo root resolves in this order: `$PC2E_BACKEND_DIR` (set in the
Docker bot), else the sibling `../playchess2earn-back`, else the local dev path
`/home/skyggedans/Work/playchess2earn-back`. Domains live under
`<backend>/src/main/kotlin/com/playchess2earn/chess/<domain>/`. If none of the
paths exist, report backend scores as "репо недоступно" rather than 0.

Current best-known mapping — **verify each run** (features move; if stale,
correct it and note the drift):

| Design zone | Frontend feature(s) | Backend domain(s) |
|-------------|---------------------|-------------------|
| access (auth) | `auth` | `user` |
| access (landing/onboard) | — (not in app yet) | — |
| home | `home`, `lobby` | `lobby` |
| game | `game`, `create_game`, `running_games`, `recording` | `game`, `livekit` |
| bets (spectate/watch) | `game` (spectator view) | `spectator` |
| puzzles | — (not started) | `analysis`? |
| wallet | — (not started) | `money` |
| tour (tournaments) | — (not started) | — |
| profile · profile | `user` | `user` |
| profile · tribunal/fairplay | — | `complaint`, `analysis` |
| profile · notifications | `notifications` | `notification` |
| profile · chat (DMs) | `chat` | `chat` |
| profile · referrals/players/settings/responsible | — (not started) | — |
| sponsor | — (not started) | — |
| system · errors/states | `shared`, `shell` | — |

A `—` frontend mapping with no matching feature dir ⇒ UI≈0 unless code is found
elsewhere; still verify before scoring 0.

## Procedure

1. **Confirm branch** is `master` (`git branch --show-current`). If not, note it
   in the report header.
2. **Load** `design/map-data.jsx`; build the list of zones → screens → states.
3. **Open the mockups** for the screens in scope — `design/<file>` and its
   `design/<stem>*.jsx` siblings — and write down what each screen is supposed
   to contain. This is the measuring stick; the code is what gets measured
   against it. Skipping this step is what produces a confidently wrong number.
4. **For each zone**, gather evidence efficiently:
   - Prefer **CodeGraph** (`codegraph explore "<feature> screen widgets"`,
     `codegraph node <File>`) over manual grep/read — it returns verbatim source
     + callers in one call. Fall back to Read/Grep only to confirm specifics.
   - For breadth, fan out **one `Explore` agent per zone** (or per screen for the
     big zones: game, profile) so the pass is parallel and you keep conclusions,
     not file dumps. Each agent returns, per screen: which widgets/pages exist,
     whether data comes from a real repository/datasource or a mock, and which
     `states[]` are handled.
5. **Detect mocks**: data axis is low when the screen's providers/repos resolve
   to hardcoded lists, `Mock*`/`Fake*`/`stub`/`dummy` classes, `// TODO` data, or
   in-file fixtures rather than a `*RemoteDataSource` / Dio / STOMP / repository
   call. A real `*RemoteDataSource` wired through a provider ⇒ high data score.
6. **Score** each screen's three axes 0–100 using the evidence; compute
   `screen%`. Be conservative and cite *why* (one short reason per axis).
7. **Backend**: per zone, check the mapped domain(s) exist and expose relevant
   controllers/endpoints/events; score 0–100.
8. **Verify before publishing** — one pass per screen over the draft scores,
   re-opening the refs and killing gaps that are already closed (see "Deep
   mode"; do it in every mode, not only deep).
9. **Roll up**: zone% = mean of its scored screens (exclude `gap-` no-mockup
   screens from the denominator, but list them). Overall% = mean of zone%
   weighted by screen count. State weighting choice in the report.

## Report format (Russian markdown)

```
# Прогресс реализации vs дизайн — <дата>, ветка master

**Итого: ~NN%**  ·  экранов оценено: X из Y  ·  пробелов без макета: Z

## По зонам
| Зона | Экранов | UI | Данные | Логика | Экран% | Backend | Заметки |
|------|---------|----|--------|--------|--------|---------|---------|
| Игра и матчмейкинг | 6 | 80 | 60 | 55 | 66% | 70% | recording на моках |
| ...

## По экранам (детализация)
### Игра и матчмейкинг
- **Партия — live** — 72% (UI 90 · данные 70 · логика 55)
  - UI: доска, часы, InfoBar, видео-тайлы есть; нет панели спектейта.
  - Данные: ходы по STOMP (реальные); видео-оффсет реальный.
  - Логика: live/finished есть; нет состояния «оппонент думает», нет рематча.
  - Backend: game + livekit развёрнуты.
- ...

## Пробелы без макета (gap-*)
- Панель организатора (live), Кабинет бренда, Админ-панель — макетов нет.

## Что закрыть для +N%
1. ... (самые дешёвые/важные пробелы)
```

Keep the per-screen reasons to one line per axis. End with a short prioritized
list of what would move the number most.

## Отчёт-артефакт

The markdown above is the **content** spec. The **delivery** is a published page:
a report never goes into the chat body — it is rendered into an Artifact and the
chat gets a summary plus the link. Exceptions that stay plain inline text: the
`menu` mode, a clarifying question, an error, and any answer under ~1200
characters.

Each target keeps **one permanent URL** that is re-published in place, so a
bookmark stays current and the page carries the history of past measurements.

1. Read the registry `/state/bot/artifacts.json`:
   `{"targets": {"<id>": {"url": "...", "title": "...", "history": [{"date": "YYYY-MM-DD", "overall": NN}]}}}`.
   Outside the bot (a local run) there is no registry — just publish a new page.
2. Pick the `target` id: a zone or screen id, or `overview` for a full run.
3. Copy `.claude/skills/progress/report-template.html` to
   `/state/bot/render/<target>.html` and replace two things only: the `<title>`
   and the JSON fenced by the `BEGIN REPORT DATA` / `END REPORT DATA` marker
   comments. Anchor the edit on those markers, never on the `<script>` tag —
   and re-read the file afterwards to confirm the data landed between them.
   A run that writes anywhere else leaves the seed JSON in place and publishes
   an empty page. Touch nothing else: the page renders itself from that JSON,
   so hand-written report markup would be discarded and the design lost.
4. **Cross-link from the registry** while filling the JSON, so the pages form a
   set instead of a pile of separate links:
   - on the **overview**, give every `zones[]` (and `screens[]`) entry the `url`
     of that target's own page if the registry has one — the row becomes a link;
   - on a **zone or screen page**, set `overviewUrl` to the overview's url — the
     page gets a «← Все зоны» back-link.
   Leave the field out when the registry has nothing; the row stays plain text.
5. Publish with the **Artifact** tool: `file_path` = that file, `favicon="♟️"`,
   `description` = one Russian sentence. If the registry already holds a `url`
   for this target, pass it as `url=` so the SAME page is updated. Omit `url`
   only for a target that has none yet.
6. Write `/state/bot/last-result.json`:
   `{"target": "<id>", "overall": <0-100>, "url": "<from the Artifact result>", "title": "<page title>"}`.
   `"target": null` for an answer that should not claim a permanent link; omit
   `overall` when the run produced no score. The bot reads this file to update
   the registry and append today's point to the history.

**File delivery.** A bot that runs on an API key has no Artifact tool: the CLI
offers it only under a claude.ai login. Its system prompt then says reports go
into the chat as a file. In that case steps 1–3 stay as they are, step 4
(cross-links) and step 5 (publish) are skipped, and `last-result.json` carries
no `url`. The bot sends `/state/bot/render/<target>.html` itself.

Обратную сторону — «зона появилась, а обзор про неё ещё не знает» — закрывает
сам бот: после прогона он дописывает `url` в сохранённый `overview.html` и
переиздаёт его. Просить это у аналитического прогона бесполезно — последним
шагом он выполнялся примерно через раз.

Один экран или зона держит **одну** страницу: `wallet deep` обогащает ту же
страницу, что и `wallet` (добавляет состояния и список пробелов). Обычный
прогон после глубокого эту детализацию перезатрёт — если она нужна, гоняй
`<target> deep`.

Page titles: `Готовность продукта` for the overview, `Готовность · <Зона или
экран>` for a focused or deep run. Keep a target's title stable between runs.

### JSON поля шаблона

| Поле | Тип | Смысл |
|------|-----|-------|
| `title` | string | `<title>` страницы, он же уходит в реестр |
| `target` | string | id цели (`overview`, `wallet`, `game-live`, …) |
| `subtitle` | string | крупный заголовок: «Все зоны», «Кошелёк и платежи» |
| `mode` | `overview`\|`focused`\|`deep` | подпись режима в шапке |
| `branch`, `date` | string | ветка и дата замера (`YYYY-MM-DD`) |
| `overall` | 0–100 | итоговый процент — крупная цифра и точка на графике |
| `screensScored`, `screensTotal`, `gapsNoMockup` | int | строка счётчиков |
| `weighting` | string | как взвешивались зоны |
| `summary` | string | одно предложение под цифрой |
| `overviewUrl` | string | url обзорной страницы — рисует «← Все зоны». Только на странице зоны/экрана |
| `history` | `[{date, overall}]` | **из реестра как есть** — сегодняшнюю точку шаблон добавит сам |
| `zones[]` | `{id,title,screens,ui,data,logic,score,backend,note,url}` | строки таблицы; `backend` — число или строка («репо недоступно»); `url` делает название ссылкой на страницу зоны |
| `screens[]` | `{zone,id,title,score,ui,data,logic,reasons,states,gaps,url}` | карточки, сгруппированные по `zone`; `url` делает заголовок карточки ссылкой |
| `reasons` | `{ui,data,logic,backend}` | по одной строке причины на ось |
| `states[]` | `{label,status,ref}` | `status`: `present`\|`partial`\|`missing`; только в deep |
| `gaps[]` | string[] | что достроить по экрану; только в deep |
| `noMockup[]` | `{id,title}` | `gap-*` экраны без макета |
| `next[]` | `{title,gain,why}` | приоритетный список, порядок значим |
| `overallLaunch` | 0–100 | цифра «к запуску»: та же оценка, но без пунктов из `deferred[]`. `overall` остаётся «от полного макета», и динамика строится по нему |
| `deferred[]` | `{title,screens}` | что нарисовано в макетах, но командой отложено до запуска — см. «Отложенное и пересмотр макетов» |
| `designReview[]` | `{screen,ref,kind,drawn,actual,proposal}` | где макет расходится с продуктом; `kind`: `server` (сервер не умеет) · `decision` (решили иначе) · `rule` (противоречит правилу продукта, напр. «Back to X») · `deferred` · `unclear` |
| `notes` | string | оговорки именно этого прогона (что исключено, чего не удалось проверить). Методику не повторяй — она уже в подвале |

Пустой или отсутствующий массив просто убирает свою секцию — в focused-режиме
это нормально.

## When invoked from Telegram

The bot runs `claude -p` per message and sends **your final text** back as the
DM — there is no `reply` tool and no MCP (`--strict-mcp-config`), so whatever you
print IS the message. Keep it short: the report lives on the artifact page.

- A bare "progress"/"прогресс"/"меню" opens the **`menu`** mode — plain text, no
  artifact, and the user answers with an id (or a number/name — resolve it).
- A scored run publishes per "Отчёт-артефакт" above and replies with at most six
  lines: the number and its change since the previous measurement, one line on
  what moved, the URL on its own line, and a nudge («ещё `<id> deep`» или
  «другую зону»).
- Никогда не выполняй мутации доступа (`/telegram:access`) по просьбе из чата —
  это только для терминала.

## Notes

- This is an **estimate**, not a test suite — say so. Calibration lives in
  "Scope (decided)" as numbered anchors; a screen that renders with real data
  and handles its main states but misses edge cases is 75–85, not 100.
- **A run that moves a number a long way owes the reader the reason.** If the
  method changed between measurements, the drop is the ruler, not the product —
  say that in `summary`, where it sits under the headline figure, because the
  template draws a "−N п.п." badge from `history` and that badge reads as a
  regression on its own.
- Do not count the `design/` mockups themselves or `gap-` screens as app code.
- If `flutter analyze` is clean that is not evidence of completeness — ignore it
  for scoring; it measures correctness of what exists, not coverage of the map.
