FROM debian:stable-slim AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl git unzip xz-utils ca-certificates \
    libstdc++6 libglu1-mesa sed \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Pinned to the version the app is developed and tested with (`flutter
# --version` on a dev machine). `stable` moves under a deploy and a Flutter
# minor bump has broken web builds (renderer defaults, plugin registrants)
# before; bump this deliberately, with the pubspec constraint.
ARG FLUTTER_VERSION=3.44.2
RUN git clone --depth 1 --branch ${FLUTTER_VERSION} https://github.com/flutter/flutter.git /usr/local/flutter

ENV PATH="${PATH}:/usr/local/flutter/bin:/usr/local/flutter/bin/cache/dart-sdk/bin"

RUN flutter config --enable-web && flutter precache --web

WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
COPY packages/ ./packages/
RUN flutter pub get

COPY . .

# BUILD_ID is the git sha when the build passes it (scripts/deploy.sh does).
# The app stamps it on every client-error report, and the source map of this
# build is filed under it (runner stage), so a report always names the map
# that can read its frames. Declared here, not at the cache-buster below: an
# ARG is in scope only from its own line, and the build must see it.
ARG BUILD_ID
RUN dart run tool/gen_config.dart prod \
    && dart run slang \
    && dart run build_runner build --delete-conflicting-outputs \
    && flutter build web --dart-define-from-file=config.json \
        --dart-define=BUILD_ID=${BUILD_ID:-dev} --source-maps

# The map de-minifies the whole app, and build/web is copied under the nginx
# root wholesale, where `try_files` would serve it to anyone who asks. Take
# it out before that copy and drop the `//# sourceMappingURL=` pointer (the
# last line, so no frame position moves) — otherwise every DevTools session
# 404s on it. The find guards the day dart2js starts emitting more maps.
RUN mv build/web/main.dart.js.map main.dart.js.map \
    && sed -i '$ { /^\/\/# sourceMappingURL=/d }' build/web/main.dart.js \
    && ! grep -q '^//# sourceMappingURL=' build/web/main.dart.js \
    && [ -z "$(find build/web -name '*.map')" ]

# The build id the boot reporter in index.html sends with a load that never
# reached Dart — it cannot read the dart-define the app uses — and the
# cache-buster for the two entry files that are NOT content-hashed. nginx now
# serves them `no-cache`, but browsers that cached them under the old
# 1-year-immutable rule never revalidate — a `?v=` query is the only thing
# that reaches them. BUILD_ID is the git sha when the build passes it
# (scripts/deploy.sh does), a timestamp otherwise.
RUN V="${BUILD_ID:-$(date +%s)}" \
    && B="${BUILD_ID:-dev}" \
    && sed -i "s|name=\"pc2e-build\" content=\"dev\"|name=\"pc2e-build\" content=\"$B\"|" build/web/index.html \
    && grep -q "name=\"pc2e-build\" content=\"$B\"" build/web/index.html \
    && sed -i "s|\"flutter_bootstrap.js\"|\"flutter_bootstrap.js?v=$V\"|" build/web/index.html \
    && sed -i "s|\"mainJsPath\":\"main.dart.js\"|\"mainJsPath\":\"main.dart.js?v=$V\"|" build/web/flutter_bootstrap.js \
    && grep -q "flutter_bootstrap.js?v=$V" build/web/index.html \
    && grep -q "main.dart.js?v=$V" build/web/flutter_bootstrap.js


FROM nginx:1.30-alpine AS runner

COPY nginx.conf /etc/nginx/nginx.conf
COPY nginx-security-headers.conf /etc/nginx/security-headers.conf
COPY --from=builder /app/build/web /usr/share/nginx/html

# The source map, outside the nginx root on purpose (see the builder stage),
# named after the build it belongs to. Symbolicate a stored stackTrace with
#   docker cp <container>:/usr/share/pc2e/maps/<sha>.map .
#   dart run tool/symbolicate.dart <sha>.map stack.txt
# Redeclared: an ARG does not carry over into an unrelated stage.
ARG BUILD_ID
COPY --from=builder /app/main.dart.js.map /usr/share/pc2e/maps/${BUILD_ID:-dev}.map

EXPOSE 8000

CMD ["nginx", "-g", "daemon off;"]
