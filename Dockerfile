# syntax=docker/dockerfile:1
#
# Pinned V release. Check https://github.com/vlang/v/tags for the current tag.
ARG V_VERSION=weekly.2026.50

FROM debian:bookworm-slim AS build
ARG V_VERSION
RUN apt-get update \
 && apt-get install -y --no-install-recommends git make gcc libc6-dev ca-certificates \
 && rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 --branch "${V_VERSION}" https://github.com/vlang/v /opt/v \
 && cd /opt/v && make
WORKDIR /src
COPY . .
RUN VJOBS=1 /opt/v/v -prod -o /out/idmesh-console src/main.v

FROM debian:bookworm-slim
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates tzdata \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --system --uid 10002 --home-dir /app --shell /usr/sbin/nologin idmesh \
 && mkdir -p /app && chown -R idmesh:idmesh /app
COPY --from=build /out/idmesh-console /usr/local/bin/idmesh-console
USER idmesh
WORKDIR /app
EXPOSE 8081
ENTRYPOINT ["idmesh-console"]
