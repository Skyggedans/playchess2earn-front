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

RUN dart run tool/gen_config.dart prod \
    && dart run slang \
    && dart run build_runner build --delete-conflicting-outputs \
    && flutter build web --dart-define-from-file=config.json

# Cache-buster for the two entry files that are NOT content-hashed. nginx now
# serves them `no-cache`, but browsers that cached them under the old
# 1-year-immutable rule never revalidate — a `?v=` query is the only thing
# that reaches them. BUILD_ID is the git sha when the build passes it
# (scripts/deploy.sh does), a timestamp otherwise.
ARG BUILD_ID
RUN V="${BUILD_ID:-$(date +%s)}" \
    && sed -i "s|\"flutter_bootstrap.js\"|\"flutter_bootstrap.js?v=$V\"|" build/web/index.html \
    && sed -i "s|\"mainJsPath\":\"main.dart.js\"|\"mainJsPath\":\"main.dart.js?v=$V\"|" build/web/flutter_bootstrap.js \
    && grep -q "flutter_bootstrap.js?v=$V" build/web/index.html \
    && grep -q "main.dart.js?v=$V" build/web/flutter_bootstrap.js


FROM nginx:1.30-alpine AS runner

COPY nginx.conf /etc/nginx/nginx.conf
COPY --from=builder /app/build/web /usr/share/nginx/html

EXPOSE 8000

CMD ["nginx", "-g", "daemon off;"]
