#!/usr/bin/env bash
#
# The web E2E in one command, locally: a throwaway backend beside the dev
# stack, two fresh players, black (k6) in the background, the Patrol test as
# white, black's verdict, and the stack torn down again. The same cycle the
# nightly .github/workflows/e2e-web.yml runs; patrol_test/README.md explains
# the pieces and the by-hand recipe.
#
# Usage:
#   tool/e2e_web.sh [options] [-- <extra patrol test args>]
#
#   --headed      show the browser (headless by default)
#   --keep        leave the stack up afterwards (stop it with
#                 ../playchess2earn-back/scripts/e2e-stack.sh down)
#   --build       rebuild the backend jar first (./gradlew bootJar)
#   -t, --target  the test file (default patrol_test/web/first_game_test.dart)
#   -v, --verbose print Patrol's whole output, not just the steps
#
# Environment:
#   BACK_DIR  the back repo (default: playchess2earn-back beside this one)
#
# Every run writes build/e2e/<time>/: patrol.log, black.log, app.log (the
# backend), accounts.log and, on a failure, the video, trace and Playwright
# report. Exits 0 only when the test passed AND black saw the resignation.
#
# Needs Docker, Java 21, Node.js and patrol_cli 4.8.0
# (`dart pub global activate patrol_cli 4.8.0`).

set -euo pipefail

FRONT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
BACK_DIR="$(realpath -m -- "${BACK_DIR:-$FRONT_DIR/../playchess2earn-back}")"
STATE_DIR="$(realpath -m -- "${E2E_STATE_DIR:-/tmp/pc2e-e2e}")"

HTTP_PORT=18080
WEB_PORT=18090
BLACK_NAME=pc2e-e2e-black
K6_IMAGE=grafana/k6:1.8.1

target=patrol_test/web/first_game_test.dart
is_headless=1
is_kept=0
is_built=0
is_verbose=0
extra=()

log() { printf '[e2e %s] %s\n' "$(date +%T)" "$*" >&2; }
die() { log "error: $*"; exit 2; }

while (($#)); do
    case "$1" in
        --headed) is_headless=0 ;;
        --keep) is_kept=1 ;;
        --build) is_built=1 ;;
        -v | --verbose) is_verbose=1 ;;
        -t | --target)
            [[ $# -ge 2 ]] || die "$1 needs a test file"
            target="$2"
            shift
            ;;
        -h | --help)
            sed -n '3,27p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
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

# --- what the run needs ------------------------------------------------------

export PATH="$PATH:$HOME/.pub-cache/bin"

for cmd in docker java node patrol; do
    command -v "$cmd" > /dev/null || die "$cmd not found (patrol_test/README.md lists what the run needs)"
done

[[ -x "$BACK_DIR/scripts/e2e-stack.sh" ]] \
    || die "no back repo with scripts/e2e-stack.sh at $BACK_DIR; set BACK_DIR"
[[ -f "$FRONT_DIR/$target" ]] || die "no test file $target"

# An OOM killer picks the backend JVM first (the largest resident process in
# the run), and the test then fails for reasons of its own.
available_mib=$(($(awk '/^MemAvailable:/ {print $2}' /proc/meminfo) / 1024))

if ((available_mib < 4096)); then
    log "warning: only ${available_mib} MiB of memory available; an OOM killer may stop the backend mid-run"
fi

if ((is_built)); then
    log "building the backend jar"
    (cd "$BACK_DIR" && ./gradlew bootJar --console=plain -q) || die "./gradlew bootJar failed"
fi

jar="$(find "$BACK_DIR/build/libs" -maxdepth 1 -name 'playchess2earn-back-*-SNAPSHOT.jar' ! -name '*-plain.jar' 2> /dev/null | head -n 1)"

[[ -n "$jar" ]] || die "no backend jar in $BACK_DIR/build/libs; run with --build"

# The jar is only as new as its build: say so when the back repo's sources
# moved on after it, or have edits it cannot contain.
last_change="$(git -C "$BACK_DIR" log -1 --format=%ct -- src build.gradle.kts settings.gradle.kts 2> /dev/null || echo 0)"
uncommitted="$(git -C "$BACK_DIR" status --porcelain -- src 2> /dev/null | head -n 1)"

if (($(stat -c %Y "$jar") < last_change)) || [[ -n "$uncommitted" ]]; then
    log "warning: the jar is older than the back repo's sources; --build rebuilds it"
fi

RUN="$FRONT_DIR/build/e2e/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$RUN"

# --- teardown, whatever happens -------------------------------------------

black_pid=""

# shellcheck disable=SC2329 # invoked by the EXIT trap
cleanup() {
    docker rm -f "$BLACK_NAME" > /dev/null 2>&1 || true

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

cd "$BACK_DIR"

# A fresh database every run: a game left over from a failed run would greet
# white on sign-in.
docker rm -f "$BLACK_NAME" > /dev/null 2>&1 || true
scripts/e2e-stack.sh down > /dev/null 2>&1 || true

log "starting the backend ($(basename "$jar"))"
JAR="$jar" CORS_SUBDOMAINS="http://localhost:$WEB_PORT" scripts/e2e-stack.sh up > "$RUN/stack.log" 2>&1 \
    || { cat "$RUN/stack.log" >&2; die "the backend did not come up (log: $RUN/stack.log)"; }
stack_done=$SECONDS

accounts="$(HTTP_URL="http://localhost:$HTTP_PORT" scripts/e2e-accounts.sh 2> "$RUN/accounts.log")" \
    || { cat "$RUN/accounts.log" >&2; die "registering the players failed"; }
eval "$accounts"
players_done=$SECONDS
log "players ready: white $E2E_WHITE_NICKNAME, black $E2E_BLACK_NICKNAME"

# Black posts the game at once and waits up to fifteen minutes for white.
docker run -i --rm --name "$BLACK_NAME" --network host \
    -e HTTP_URL="http://localhost:$HTTP_PORT" -e E2E_BLACK -e E2E_WHITE_NICKNAME \
    "$K6_IMAGE" run --quiet - < e2e/black.js > "$RUN/black.log" 2>&1 &
black_pid=$!

for _ in $(seq 1 30); do
    grep -q 'E2E_LOBBY_ID=' "$RUN/black.log" && break
    kill -0 "$black_pid" 2> /dev/null || break
    sleep 1
done

grep -q 'E2E_LOBBY_ID=' "$RUN/black.log" \
    || { cat "$RUN/black.log" >&2; die "black never posted its game"; }
log "black posted its game; starting Patrol (the first run also downloads Chromium)"

# --- white: the Patrol test --------------------------------------------------

cd "$FRONT_DIR"

patrol_args=(
    test -d chrome -t "$target"
    --dart-define-from-file=patrol_test/e2e.json
    --dart-define=E2E_WHITE_EMAIL="${E2E_WHITE%%:*}"
    --dart-define=E2E_PASSWORD="${E2E_WHITE#*:}"
    --dart-define=E2E_BLACK_NICKNAME="$E2E_BLACK_NICKNAME"
    --web-port "$WEB_PORT" --web-workers 1 --web-locale en-US
    --web-server-timeout 600 --web-viewport '{"width":1440,"height":900}'
    --web-video retain-on-failure --web-trace retain-on-failure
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

if ((patrol_rc == 0)); then
    for _ in $(seq 1 60); do
        kill -0 "$black_pid" 2> /dev/null || break
        sleep 1
    done
fi

docker rm -f "$BLACK_NAME" > /dev/null 2>&1 || true

set +e
wait "$black_pid" 2> /dev/null
black_rc=$?
set -e
black_pid=""

grep -oE 'black: (white played|the game ended).*' "$RUN/black.log" \
    | sed 's/" source=console$//' >&2 || true

summary="stack $((stack_done - started)) s, players $((players_done - stack_done)) s, patrol $((patrol_done - players_done)) s, total $((SECONDS - started)) s"
echo "$summary; patrol exit $patrol_rc, black exit $black_rc" > "$RUN/summary.txt"

if ((patrol_rc == 0 && black_rc == 0)); then
    log "PASSED ($summary)"
    exit 0
fi

log "FAILED: patrol exit $patrol_rc, black exit $black_rc ($summary)"
log "logs: $RUN (patrol.log, black.log, app.log; video and trace under test-results/)"
exit 1
