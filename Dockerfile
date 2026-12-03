# syntax=docker/dockerfile:1
ARG ELIXIR_IMAGE=hexpm/elixir:1.18.4-erlang-27.3.4.16-alpine-3.24.1@sha256:9c12a1eb55d5e0b63b0305738acbfcab07888cb6c448055f915815d7340a0fa0
ARG RUNTIME_IMAGE=alpine:3.24.1@sha256:28bd5fe8b56d1bd048e5babf5b10710ebe0bae67db86916198a6eec434943f8b

FROM ${ELIXIR_IMAGE} AS build
ENV MIX_ENV=prod
WORKDIR /app
RUN mix local.hex --force && mix local.rebar --force
COPY mix.exs mix.lock ./
RUN mix deps.get --only prod
COPY config/config.exs config/prod.exs config/
RUN mix deps.compile
COPY lib lib
RUN mix compile
COPY config/runtime.exs config/
RUN mix release

FROM ${RUNTIME_IMAGE}
# hadolint ignore=DL3018
RUN apk add --no-cache libstdc++ libgcc ncurses-libs openssl
WORKDIR /app
COPY --from=build /app/_build/prod/rel/mct_nuke ./
ENV LANG=C.UTF-8 \
    RELEASE_DISTRIBUTION=none \
    RELEASE_TMP=/tmp \
    BIND_TO_IP=0.0.0.0 \
    BIND_TO_PORT=8081 \
    NUKE_URL=http://localhost:8785
USER 65534:65534
EXPOSE 8081
# Shell form so that BIND_TO_PORT expands at check time
# hadolint ignore=DL3025
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD wget -q -O /dev/null "http://127.0.0.1:${BIND_TO_PORT}/dictionary.json" || exit 1
CMD ["/app/bin/mct_nuke", "start"]
