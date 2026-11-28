# Build stage: kompilasi AOT server Dart Estopa Kos menjadi binary Linux ringan
FROM dart:stable AS build

WORKDIR /app

COPY pubspec.yaml pubspec.lock ./
RUN dart pub get

COPY *.dart ./
RUN mkdir -p /app/bin && dart compile exe server.dart -o /app/bin/server

# Runtime stage: image minimal dengan ca-certificates untuk TLS (Neon/Supabase/Duitku/Gmail SMTP)
FROM debian:bookworm-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY --from=build /app/bin/server /app/bin/server

ENV PORT=8080
EXPOSE 8080

CMD ["/app/bin/server"]
