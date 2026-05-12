FROM debian:stable-slim AS builder

RUN apt-get update && apt-get install -y --no-install-recommends \
    curl git unzip xz-utils ca-certificates \
    libstdc++6 libglu1-mesa sed \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

RUN git clone --depth 1 --branch stable https://github.com/flutter/flutter.git /usr/local/flutter

ENV PATH="${PATH}:/usr/local/flutter/bin:/usr/local/flutter/bin/cache/dart-sdk/bin"

RUN flutter config --enable-web && flutter precache --web

WORKDIR /app
COPY pubspec.yaml pubspec.lock ./
COPY packages/ ./packages/
RUN flutter pub get

COPY . .

ARG CONFIG_FILE=config-prod.json
COPY ${CONFIG_FILE} ./config-prod.json

RUN dart run dart_define generate --force \
    && dart run build_runner build --delete-conflicting-outputs \
    && flutter build web --dart-define-from-file=config-prod.json


FROM nginx:stable-alpine AS runner

COPY nginx.conf /etc/nginx/nginx.conf
COPY --from=builder /app/build/web /usr/share/nginx/html

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
