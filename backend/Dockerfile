# syntax=docker/dockerfile:1
# Build context: repository root (see docker-compose.yml) - the migrations are
# embedded at compile time and the dumps are copied for the importer.
FROM rust:1-bookworm AS builder
WORKDIR /build
COPY database/migrations database/migrations
COPY backend backend
WORKDIR /build/backend
RUN --mount=type=cache,target=/usr/local/cargo/registry \
    --mount=type=cache,target=/build/backend/target \
    cargo build --release --locked --bins \
    && mkdir -p /out \
    && cp target/release/server target/release/import /out/

FROM debian:bookworm-slim
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=builder /out/server /out/import /usr/local/bin/
COPY database/data database/data
ENV BIND_ADDR=0.0.0.0:8080
EXPOSE 8080
CMD ["server"]
