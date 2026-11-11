#!/usr/bin/env bash
#
# The web E2E in one command, locally or in CI: a throwaway backend beside the
# dev stack, two fresh players, black (k6) in the background when the test
# plays against it, the Patrol test as white, black's verdict, and the stack
# torn down again. The scheduled `e2e-web` job of .gitlab-ci.yml runs
# `tool/e2e_web.sh --all`; patrol_test/README.md explains the pieces and the
# by-hand recipe.
#
# Usage:
#   tool/e2e_web.sh [options] [-- <extra patrol test args>]
#
#   -t, --target FILE    the test file (default patrol_test/web/first_game_test.dart)
#   --all                every patrol_test/web/*_test.dart, each on a fresh stack
#   --headed             show the browser (headless by default)
#   --keep               leave the stack up afterwards (not with --all)
#   --build              rebuild the backend jar first (./gradlew bootJar)
#   --black, --no-black  start black, or not, whatever the test file says
#   -v, --verbose        print Patrol's whole output, not just the steps
#
# Black starts for a test file whose header has the line
#   // e2e-needs: black [<scenario>]
# and that run passes only if black, too, saw its game through. The scenario
# is one of e2e/black.js's (first-game, the default, rematch, takeback,
# crazyhouse).
#
# A file whose header has the line
#   // e2e-needs: sponsor [visitor|member|owner|campaign|admin|missions|packages]
# gets a public brand seeded before Patrol starts (the back repo's
# scripts/e2e-sponsor.sh): black is the person behind it, white visits it, and
# the word says what else white is to it (a finance member, an owner, an admin)
# and what else the brand has going on; no word means visitor, and any other
# word is refused before the stack boots. `missions`, `campaign` and `owner`
# boot the backend with money and sponsor money enforced, since a launch holds
# nothing otherwise. The seed's E2E_SPONSOR_* values reach the test as
# --dart-defines.
#
# A file whose header has the line
#   // e2e-needs: fairplay accused|victim|moderator|panelist
# runs on a backend with money enforced, and gets a guilty engine verdict
# seeded before Patrol starts (the back repo's scripts/e2e-fairplay.sh) about a
# real $10 round: with `accused` white is the one convicted and locked, with
# `victim` white is the one refunded and the verdict has since been overturned
# on appeal. The seed's E2E_FAIRPLAY_* values reach the test as --dart-defines.
#
# A file whose header has the line
#   // e2e-needs: profile [friends|notifications]
# gets white and black made friends before Patrol starts (the back repo's
# scripts/e2e-profile.sh), so a friend's row has something in it and both
# inboxes hold a notification. With `notifications` the oldest of white's is
# also dated three days back, which is the only way to have a row under
# "Earlier" — the server stamps a notification when it writes it. No money and
# no chain: nothing here is played or paid. The seed's E2E_PROFILE_* values
# reach the test as --dart-defines.
#
# A file whose header has the line
#   // e2e-needs: wallet [withdraw|kyc]
# runs on a backend with a chain of its own (E2E_CHAIN=anvil: ETH on the
# stand's Anvil, the no-KYC allowance enforced, KYC files on disk), and gets a
# wallet seeded before Patrol starts (the back repo's scripts/e2e-wallet.sh):
# white has $300 to withdraw and black is an admin who approves what white
# asks for. With `withdraw`, the default, white has no KYC at all; with `kyc`,
# white's verification was rejected on the ID photo, the selfie accepted; any
# other word is refused. The seed's E2E_WALLET_* values reach the test as
# --dart-defines.
#
# A file whose header has the line
#   // e2e-needs: tournament
# gets one free public arena seeded before Patrol starts (the back repo's
# scripts/e2e-tournament.sh): black created it and it starts two hours out, so
# it stays scheduled for the whole run — white can take a seat in it and nobody
# is paired. No money and no chain. The seed's E2E_TOURNAMENT_* values reach
# the test as --dart-defines.
#
# A file whose header has the line
#   // e2e-needs: signup
# runs on a backend that asks for no e-mail confirmation
# (EMAIL_CONFIRMATION_REQUIRED=false), so the account a visitor creates in the
# form is usable at once. Nothing is seeded: the newcomer is the test's own.
#
# Environment:
#   E2E_VIDEO    Playwright's video mode for the run: `on` keeps the recording
#                of a passing test too (default retain-on-failure), for a run
#                that is made to be watched
#   BACK_DIR     the back repo (default: playchess2earn-back beside this one)
#   JAR          the backend jar (default: the one in BACK_DIR/build/libs)
#   E2E_RUN_DIR  where a run writes (default: build/e2e/<time>)
#   ACCEPT_TIMEOUT_MS, TIMEOUT_MS  passed on to black (e2e/black.js)
#   E2E_SCENARIO black's scenario, when the test file's marker names none
#
# A run writes patrol.log, black.log, app.log (the backend), accounts.log,
# summary.txt and, on a failure, the video, trace and Playwright report under
# test-results/. Exits 0 only when every test passed.
#
# Needs Docker, Java 21, Node.js and patrol_cli 4.8.0
# (`dart pub global activate patrol_cli 4.8.0`); black runs in Docker unless
# a k6 binary is on PATH.

set -euo pipefail

FRONT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
BACK_DIR="$(realpath -m -- "${BACK_DIR:-$FRONT_DIR/../playchess2earn-back}")"
STATE_DIR="$(realpath -m -- "${E2E_STATE_DIR:-/tmp/pc2e-e2e}")"
SELF="$FRONT_DIR/tool/e2e_web.sh"

HTTP_PORT=18080
WEB_PORT=18090
BLACK_NAME=pc2e-e2e-black
K6_IMAGE=grafana/k6:1.8.1
BLACK_MARKER='^// e2e-needs: black'
# The word after `black` on the marker line, when it looks like a scenario.
SCENARIO_WORD='^[a-z][a-z0-9-]*$'
SPONSOR_MARKER='^// e2e-needs: sponsor'
FAIRPLAY_MARKER='^// e2e-needs: fairplay'
WALLET_MARKER='^// e2e-needs: wallet'
PROFILE_MARKER='^// e2e-needs: profile'
TOURNAMENT_MARKER='^// e2e-needs: tournament'
SIGNUP_MARKER='^// e2e-needs: signup'

target=patrol_test/web/first_game_test.dart
is_all=0
is_headless=1
is_kept=0
is_built=0
is_verbose=0
black_mode=auto
extra=()
# What --all hands on to each file's own run.
passthrough=()

log() { printf '[e2e %s] %s\n' "$(date +%T)" "$*" >&2; }
die() { log "error: $*"; exit 2; }

while (($#)); do
    case "$1" in
        --all) is_all=1 ;;
        --headed) is_headless=0 && passthrough+=(--headed) ;;
        --keep) is_kept=1 ;;
        --build) is_built=1 ;;
        --black) black_mode=on && passthrough+=(--black) ;;
        --no-black) black_mode=off && passthrough+=(--no-black) ;;
        -v | --verbose) is_verbose=1 && passthrough+=(--verbose) ;;
        -t | --target)
            [[ $# -ge 2 ]] || die "$1 needs a test file"
            target="$2"
            shift
            ;;
        -h | --help)
            # The whole header: everything up to the first blank line.
            sed -n '3,/^$/p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        --)
            shift
            extra=("$@")
            break
            ;;
        *) die "unknown option $1 (see --help)" ;;
    esac
    shift
done

# --- what every run needs -----------------------------------------------------

export PATH="$PATH:$HOME/.pub-cache/bin"

for cmd in docker java node patrol; do
    command -v "$cmd" > /dev/null || die "$cmd not found (patrol_test/README.md lists what the run needs)"
done

[[ -x "$BACK_DIR/scripts/e2e-stack.sh" ]] \
    || die "no back repo with scripts/e2e-stack.sh at $BACK_DIR; set BACK_DIR"

if ((is_built)); then
    log "building the backend jar"
    (cd "$BACK_DIR" && ./gradlew bootJar --console=plain -q) || die "./gradlew bootJar failed"
fi

jar="${JAR:-}"

if [[ -n "$jar" ]]; then
    [[ -f "$jar" ]] || die "JAR=$jar does not exist"
else
    jar="$(find "$BACK_DIR/build/libs" -maxdepth 1 -name 'playchess2earn-back-*-SNAPSHOT.jar' ! -name '*-plain.jar' 2> /dev/null | head -n 1)"

    [[ -n "$jar" ]] || die "no backend jar in $BACK_DIR/build/libs; run with --build"

    # The jar is only as new as its build: say so when the back repo's sources
    # moved on after it, or have edits it cannot contain.
    last_change="$(git -C "$BACK_DIR" log -1 --format=%ct -- src build.gradle.kts settings.gradle.kts 2> /dev/null || echo 0)"
    uncommitted="$(git -C "$BACK_DIR" status --porcelain -- src 2> /dev/null | head -n 1)"

    if (($(stat -c %Y "$jar") < ${last_change:-0})) || [[ -n "$uncommitted" ]]; then
        log "warning: the jar is older than the back repo's sources; --build rebuilds it"
    fi
fi

jar="$(realpath -- "$jar")"

# An OOM killer picks the backend JVM first (the largest resident process in
# the run), and the test then fails for reasons of its own.
available_mib=$(($(awk '/^MemAvailable:/ {print $2}' /proc/meminfo) / 1024))

if ((available_mib < 4096)); then
    log "warning: only ${available_mib} MiB of memory available; an OOM killer may stop the backend mid-run"
fi

# --- every file, one after another ---------------------------------------------

if ((is_all)); then
    ((is_kept)) && die "--keep does not go with --all: each file gets its own stack"

    base="$(realpath -m -- "${E2E_RUN_DIR:-$FRONT_DIR/build/e2e/$(date +%Y%m%d-%H%M%S)}")"
    mapfile -t files < <(cd "$FRONT_DIR" && find patrol_test/web -name '*_test.dart' | sort)

    ((${#files[@]})) || die "no test files under patrol_test/web"

    failed=0
    rows=()

    for file in "${files[@]}"; do
        log "=== $file"

        child=(-t "$file" "${passthrough[@]}")
        ((${#extra[@]})) && child+=(-- "${extra[@]}")
        began=$SECONDS

        if JAR="$jar" E2E_RUN_DIR="$base/$(basename "$file" .dart)" "$SELF" "${child[@]}"; then
            rows+=("| \`$file\` | passed | $((SECONDS - began)) s |")
        else
            failed=$((failed + 1))
            rows+=("| \`$file\` | **FAILED** | $((SECONDS - began)) s |")
        fi
    done

    table="$(printf '%s\n' '| Test | Result | Time |' '| --- | --- | --- |' "${rows[@]}")"

    printf '\n%s\n\n' "$table" >&2

    if ((failed)); then
        log "FAILED: $failed of ${#files[@]} files (logs: $base)"
        exit 1
    fi

    log "PASSED: all ${#files[@]} files"
    exit 0
fi

# --- one file -----------------------------------------------------------------

[[ -f "$FRONT_DIR/$target" ]] || die "no test file $target"

case "$black_mode" in
    on) is_black=1 ;;
    off) is_black=0 ;;
    *)
        if grep -qE "$BLACK_MARKER" "$FRONT_DIR/$target"; then
            is_black=1
        else
            is_black=0
        fi
        ;;
esac

# The scenario black plays: the marker's word, else the environment's, else
# black.js's own default (first-game).
# `|| true`: a file without the marker is a grep that finds nothing, which
# pipefail would turn into the whole script's exit.
marker_word="$({ grep -m1 -E "$BLACK_MARKER" "$FRONT_DIR/$target" 2> /dev/null || true; } | awk '{print $4}')"

if [[ "$marker_word" =~ $SCENARIO_WORD ]]; then
    export E2E_SCENARIO="$marker_word"
elif [[ -n "${E2E_SCENARIO:-}" ]]; then
    export E2E_SCENARIO
else
    export E2E_SCENARIO=first-game
fi

# A fair-play file needs money enforced from the boot: a refund pays only on a
# round the ledger settled. Its word is the seed's role.
fairplay_role=""
money_enforce=false

if grep -qE "$FAIRPLAY_MARKER" "$FRONT_DIR/$target"; then
    fairplay_role="$(grep -m1 -E "$FAIRPLAY_MARKER" "$FRONT_DIR/$target" | awk '{print $4}')"

    # Anything but a word the seed knows is read as `accused` rather than
    # refused, so a mistyped role still seeds a verdict instead of nothing.
    case "$fairplay_role" in
        victim | moderator | panelist) ;;
        *) fairplay_role=accused ;;
    esac
    money_enforce=true
fi

# A wallet file needs a chain from the boot: a withdrawal has to be broadcast
# somewhere, and the allowance and the KYC files are boot settings. Its word is
# the seed's role: none means withdraw, and any other word is refused rather
# than read as withdraw, which would seed the wrong white for a mistyped kyc.
wallet_role=""
chain=""

if grep -qE "$WALLET_MARKER" "$FRONT_DIR/$target"; then
    wallet_role="$(grep -m1 -E "$WALLET_MARKER" "$FRONT_DIR/$target" | awk '{print $4}')"

    case "$wallet_role" in
        "") wallet_role=withdraw ;;
        withdraw | kyc) ;;
        *) die "$target: unknown wallet role '$wallet_role' (withdraw or kyc)" ;;
    esac

    chain=anvil
fi

# A profile file's word says which state the two players are left in; none
# means friends. Read here, before the stack boots, so a mistyped word dies at
# once rather than seeding the wrong thing.
profile_role=""

if grep -qE "$PROFILE_MARKER" "$FRONT_DIR/$target"; then
    profile_role="$(grep -m1 -E "$PROFILE_MARKER" "$FRONT_DIR/$target" | awk '{print $4}')"

    case "$profile_role" in
        "") profile_role=friends ;;
        friends | notifications) ;;
        *) die "$target: unknown profile role '$profile_role' (friends or notifications)" ;;
    esac
fi

# A sponsor file's word is the seed's role. Read here, before the stack boots,
# so that a mistyped word dies at once and a role that moves money gets it
# enforced from the boot; none means visitor.
sponsor_role=""
sponsor_enforce=false

if grep -qE "$SPONSOR_MARKER" "$FRONT_DIR/$target"; then
    sponsor_role="$(grep -m1 -E "$SPONSOR_MARKER" "$FRONT_DIR/$target" | awk '{print $4}')"

    case "$sponsor_role" in
        "") sponsor_role=visitor ;;
        visitor | member | admin | packages) ;;
        owner | campaign | missions)
            money_enforce=true
            sponsor_enforce=true
            ;;
        *) die "$target: unknown sponsor role '$sponsor_role' (visitor member owner campaign admin missions packages)" ;;
    esac
fi

RUN="$(realpath -m -- "${E2E_RUN_DIR:-$FRONT_DIR/build/e2e/$(date +%Y%m%d-%H%M%S)}")"
mkdir -p "$RUN"

black_pid=""

stop_black() {
    docker rm -f "$BLACK_NAME" > /dev/null 2>&1 || true

    if [[ -n "$black_pid" ]]; then
        kill "$black_pid" 2> /dev/null || true
    fi
}

# --- teardown, whatever happens -------------------------------------------

# shellcheck disable=SC2329 # invoked by the EXIT trap
cleanup() {
    stop_black

    if [[ -n "$black_pid" ]]; then
        wait "$black_pid" 2> /dev/null || true
    fi

    cp "$STATE_DIR/app.log" "$RUN/app.log" 2> /dev/null || true

    if ((is_kept)); then
        log "the stack stays up: http://localhost:$HTTP_PORT (stop it: $BACK_DIR/scripts/e2e-stack.sh down)"
    else
        (cd "$BACK_DIR" && scripts/e2e-stack.sh down > /dev/null 2>&1) || true
    fi
}

trap cleanup EXIT
trap 'exit 130' INT TERM

started=$SECONDS

# --- the backend and the two players ----------------------------------------

# A tournament file gets its arena seeded; a sign-up file gets a backend that
# lets the account it creates be used without an e-mail link.
is_tournament=0
grep -qE "$TOURNAMENT_MARKER" "$FRONT_DIR/$target" && is_tournament=1

email_confirmation=true
grep -qE "$SIGNUP_MARKER" "$FRONT_DIR/$target" && email_confirmation=false

cd "$BACK_DIR"

# A fresh database every run: a game left over from a failed run would greet
# white on sign-in.
docker rm -f "$BLACK_NAME" > /dev/null 2>&1 || true
scripts/e2e-stack.sh down > /dev/null 2>&1 || true

log "starting the backend ($(basename "$jar")) for $target$([[ "$money_enforce" == true ]] && echo ', money enforced')$([[ -n "$chain" ]] && echo ", on a chain of its own ($chain)")"
E2E_MONEY_ENFORCE="$money_enforce" E2E_SPONSOR_ENFORCE="$sponsor_enforce" E2E_EMAIL_CONFIRMATION_REQUIRED="$email_confirmation" E2E_CHAIN="$chain" JAR="$jar" CORS_SUBDOMAINS="http://localhost:$WEB_PORT" \
    scripts/e2e-stack.sh up > "$RUN/stack.log" 2>&1 \
    || { cat "$RUN/stack.log" >&2; die "the backend did not come up (log: $RUN/stack.log)"; }
stack_done=$SECONDS

# Not into $GITHUB_ENV: in Actions the script would write there instead of
# printing the exports this run evaluates.
accounts="$(env -u GITHUB_ENV HTTP_URL="http://localhost:$HTTP_PORT" scripts/e2e-accounts.sh 2> "$RUN/accounts.log")" \
    || { cat "$RUN/accounts.log" >&2; die "registering the players failed"; }
eval "$accounts"
players_done=$SECONDS
log "players ready: white $E2E_WHITE_NICKNAME, black $E2E_BLACK_NICKNAME"

# The brand a sponsor test visits, seeded once both players exist: black is the
# person behind it, and the marker's word says whether white is a member too.
sponsor_defines=()

if [[ -n "$sponsor_role" ]]; then
    sponsor="$(env -u GITHUB_ENV HTTP_URL="http://localhost:$HTTP_PORT" scripts/e2e-sponsor.sh "$sponsor_role" 2> "$RUN/seed.log")" \
        || { cat "$RUN/seed.log" >&2; die "seeding the sponsor failed"; }
    eval "$sponsor"
    log "sponsor seeded: $E2E_SPONSOR_SLUG (white as $sponsor_role)"

    for name in $(compgen -v E2E_SPONSOR_); do
        sponsor_defines+=("--dart-define=$name=${!name}")
    done
fi

# The verdict a fair-play test lives through, seeded once both players exist.
fairplay_defines=()

if [[ -n "$fairplay_role" ]]; then
    fairplay="$(env -u GITHUB_ENV HTTP_URL="http://localhost:$HTTP_PORT" scripts/e2e-fairplay.sh "$fairplay_role" 2> "$RUN/seed.log")" \
        || { cat "$RUN/seed.log" >&2; die "seeding the fair-play verdict failed"; }
    eval "$fairplay"
    if [[ "$fairplay_role" == moderator ]]; then
        log "fair-play verdict seeded: case #$E2E_FAIRPLAY_CASE_ID against $E2E_FAIRPLAY_ACCUSED (the test signs in as $E2E_FAIRPLAY_MODERATOR_NICKNAME, paid $E2E_FAIRPLAY_MOD_FEE of the $E2E_FAIRPLAY_FINE fine)"
    else
        log "fair-play verdict seeded: case #$E2E_FAIRPLAY_CASE_ID against $E2E_FAIRPLAY_ACCUSED (white as $fairplay_role)"
    fi

    for name in $(compgen -v E2E_FAIRPLAY_); do
        fairplay_defines+=("--dart-define=$name=${!name}")
    done
fi

# The money and the admin a wallet test needs, seeded once both players exist.
wallet_defines=()

if [[ -n "$wallet_role" ]]; then
    wallet="$(env -u GITHUB_ENV HTTP_URL="http://localhost:$HTTP_PORT" scripts/e2e-wallet.sh "$wallet_role" 2> "$RUN/seed.log")" \
        || { cat "$RUN/seed.log" >&2; die "seeding the wallet failed"; }
    eval "$wallet"
    log "wallet seeded: white has \$$E2E_WALLET_AVAILABLE, \$$E2E_WALLET_ALLOWANCE of it without KYC (white as $wallet_role)"

    for name in $(compgen -v E2E_WALLET_); do
        wallet_defines+=("--dart-define=$name=${!name}")
    done
fi

# The friendship, and the dated notification, a profile test reads. No chain
# and no enforcement: nothing here is played or paid for.
profile_defines=()

if [[ -n "$profile_role" ]]; then
    profile="$(env -u GITHUB_ENV HTTP_URL="http://localhost:$HTTP_PORT" scripts/e2e-profile.sh "$profile_role" 2> "$RUN/seed.log")" \
        || { cat "$RUN/seed.log" >&2; die "seeding the profile failed"; }
    eval "$profile"
    log "profile seeded: white and black are friends (white as $profile_role)"

    for name in $(compgen -v E2E_PROFILE_); do
        profile_defines+=("--dart-define=$name=${!name}")
    done
fi

# The arena a tournament test takes a seat in. No chain and no enforcement:
# it is free, and nothing in it is played.
tournament_defines=()

if ((is_tournament)); then
    tournament="$(env -u GITHUB_ENV HTTP_URL="http://localhost:$HTTP_PORT" scripts/e2e-tournament.sh 2> "$RUN/seed.log")" \
        || { cat "$RUN/seed.log" >&2; die "seeding the tournament failed"; }
    eval "$tournament"
    log "tournament seeded: \"$E2E_TOURNAMENT_NAME\" ($E2E_TOURNAMENT_ID)"

    for name in $(compgen -v E2E_TOURNAMENT_); do
        tournament_defines+=("--dart-define=$name=${!name}")
    done
fi

if ((is_black)); then
    # Black posts its game at once and waits for white (fifteen minutes unless
    # ACCEPT_TIMEOUT_MS says otherwise).
    export HTTP_URL="http://localhost:$HTTP_PORT"

    if command -v k6 > /dev/null; then
        k6 run --quiet e2e/black.js > "$RUN/black.log" 2>&1 &
    else
        docker run -i --rm --name "$BLACK_NAME" --network host \
            -e HTTP_URL -e E2E_BLACK -e E2E_WHITE_NICKNAME -e E2E_SCENARIO -e ACCEPT_TIMEOUT_MS -e TIMEOUT_MS \
            "$K6_IMAGE" run --quiet - < e2e/black.js > "$RUN/black.log" 2>&1 &
    fi

    black_pid=$!

    for _ in $(seq 1 30); do
        grep -q 'E2E_LOBBY_ID=' "$RUN/black.log" && break
        kill -0 "$black_pid" 2> /dev/null || break
        sleep 1
    done

    grep -q 'E2E_LOBBY_ID=' "$RUN/black.log" \
        || { cat "$RUN/black.log" >&2; die "black never posted its game"; }
    log "black posted its game (scenario $E2E_SCENARIO); starting Patrol (the first run also downloads Chromium)"
else
    log "no black for this file; starting Patrol (the first run also downloads Chromium)"
fi

# --- white: the Patrol test --------------------------------------------------

# --web-server-timeout is in seconds, the other --web-*-timeouts milliseconds:
# ten minutes for the web compile and for the test, twenty for the whole run.

cd "$FRONT_DIR"

patrol_args=(
    test -d chrome -t "$target"
    --dart-define-from-file=patrol_test/e2e.json
    --dart-define=E2E_WHITE_EMAIL="${E2E_WHITE%%:*}"
    --dart-define=E2E_PASSWORD="${E2E_WHITE#*:}"
    --dart-define=E2E_BLACK_NICKNAME="$E2E_BLACK_NICKNAME"
    --dart-define=E2E_BLACK_EMAIL="${E2E_BLACK%%:*}"
    --dart-define=E2E_WHITE_NICKNAME="$E2E_WHITE_NICKNAME"
    "${sponsor_defines[@]}"
    "${fairplay_defines[@]}"
    "${wallet_defines[@]}"
    "${profile_defines[@]}"
    "${tournament_defines[@]}"
    --web-port "$WEB_PORT" --web-workers 1 --web-locale en-US
    --web-server-timeout 600 --web-timeout 600000 --web-global-timeout 1200000
    --web-browser-timeout 180000 --web-viewport '{"width":1440,"height":900}'
    --web-permissions '["clipboard-read","clipboard-write"]'
    --web-video "${E2E_VIDEO:-retain-on-failure}" --web-trace retain-on-failure
    --web-results-dir "$RUN/test-results" --web-report-dir "$RUN/playwright-report"
    --show-flutter-logs
)

((is_headless)) && patrol_args+=(--web-headless)

# The test's own [e2e] step lines and Patrol's verdict; -v for everything.
# PatrolBinding's teardown line repeats the failure as escaped JSON.
show() {
    if ((is_verbose)); then
        cat
    else
        grep --line-buffered -E '\[e2e\]|✅|❌|Total:|Duration:|EXCEPTION|The following|TimeoutException' \
            | grep --line-buffered -v '^PatrolBinding:'
    fi
}

set +e
LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 patrol "${patrol_args[@]}" "${extra[@]}" 2>&1 \
    | tee "$RUN/patrol.log" | show
patrol_rc=${PIPESTATUS[0]}
set -e
patrol_done=$SECONDS

# --- black's verdict ------------------------------------------------------------

black_rc=0
black_note="no black"

if ((is_black)); then
    if ((patrol_rc == 0)); then
        for _ in $(seq 1 60); do
            kill -0 "$black_pid" 2> /dev/null || break
            sleep 1
        done
    fi

    stop_black

    set +e
    wait "$black_pid" 2> /dev/null
    black_rc=$?
    set -e
    black_pid=""
    black_note="black exit $black_rc"

    # Black's own story of the game, without the polling noise.
    grep -oE 'black: .*' "$RUN/black.log" \
        | grep -vE 'still waiting|retrying|STOMP connected|subscribed to|signed in as|lobby .* posted' \
        | sed 's/" source=console$//' >&2 || true
fi

summary="stack $((stack_done - started)) s, players $((players_done - stack_done)) s, patrol $((patrol_done - players_done)) s, total $((SECONDS - started)) s"
echo "$target: $summary; patrol exit $patrol_rc, $black_note" > "$RUN/summary.txt"

if ((patrol_rc == 0 && black_rc == 0)); then
    log "PASSED $target ($summary)"
    exit 0
fi

log "FAILED $target: patrol exit $patrol_rc, $black_note ($summary)"
log "logs: $RUN (patrol.log, black.log, app.log; video and trace under test-results/)"
exit 1
