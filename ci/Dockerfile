# The image every job in .gitlab-ci.yml runs in, except `ci-image` itself,
# which builds it on the runner (`docker build ci/`) at the start of every
# pipeline. It is never pushed anywhere: an unchanged file rebuilds from
# Docker's layer cache in a second, a changed one is rebuilt and retagged
# before the jobs that use it start.
#
# Flutter as the web image's builder stage installs it (../Dockerfile), plus
# what only the web E2E needs: Java for the backend jar, Node for Patrol's
# Playwright, Chromium's system libraries, k6 for black, and the Docker CLI for
# the back's scripts/e2e-stack.sh.
FROM debian:trixie-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bash ca-certificates curl git jq procps unzip xz-utils zip \
        libglu1-mesa libstdc++6 \
    && rm -rf /var/lib/apt/lists/*

# In step with the Dockerfile's ARG FLUTTER_VERSION: the version the app is
# developed, tested and shipped with. Change the two together.
ARG FLUTTER_VERSION=3.44.2
RUN git clone --depth 1 --branch "${FLUTTER_VERSION}" https://github.com/flutter/flutter.git /usr/local/flutter

ENV PATH="/usr/local/flutter/bin:/usr/local/flutter/bin/cache/dart-sdk/bin:${PATH}"

# Jobs run as root on a checkout the runner owns; git would otherwise refuse
# to read Flutter's own clone as "dubious ownership".
RUN git config --global --add safe.directory '*' \
    && flutter config --no-analytics --enable-web \
    && dart --disable-analytics \
    && flutter precache --web

# A throwaway app taken through `flutter test` once, so the engine artifacts
# the tests need are in the image and not downloaded again by every job.
RUN flutter create --platforms=web /tmp/warmup \
    && cd /tmp/warmup \
    && flutter test \
    && rm -rf /tmp/warmup /root/.pub-cache

COPY --from=eclipse-temurin:21-jre-noble /opt/java/openjdk /opt/java/openjdk
ENV JAVA_HOME=/opt/java/openjdk
ENV PATH="${JAVA_HOME}/bin:${PATH}"

COPY --from=node:22-trixie-slim /usr/local/bin/node /usr/local/bin/node
COPY --from=node:22-trixie-slim /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

# Two browsers, on purpose. Debian's Chromium is the one `flutter devices`
# has to find for `patrol test -d chrome` to have a device at all; the one
# Playwright drives is downloaded by Patrol on its first run, into the
# runner's persistent /ci-cache (PLAYWRIGHT_BROWSERS_PATH), and needs its
# system libraries here.
RUN apt-get update \
    && apt-get install -y --no-install-recommends chromium \
    && npx -y playwright install-deps chromium \
    && rm -rf /var/lib/apt/lists/* /root/.npm
ENV CHROME_EXECUTABLE=/usr/bin/chromium

# In step with the back repo's ci/Dockerfile.
COPY --from=grafana/k6:1.8.1 /usr/bin/k6 /usr/local/bin/k6
COPY --from=docker:29-cli /usr/local/bin/docker /usr/local/bin/docker
