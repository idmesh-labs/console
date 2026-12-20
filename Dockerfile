# Pinned V release. The project needs the json2 module (weekly.2026.50+).
# Check https://github.com/vlang/v/releases for available releases.
#
# BASE_IMAGE can point at a locally available mirror, for example:
#   docker build --build-arg BASE_IMAGE=docker.arvancloud.ir/library/ubuntu:24.04 .
ARG V_VERSION=weekly.2026.50
ARG BASE_IMAGE=debian:bookworm-slim

FROM ${BASE_IMAGE} AS build
ARG V_VERSION
RUN apt-get update \
 && apt-get install -y --no-install-recommends curl unzip ca-certificates gcc libc6-dev \
 && rm -rf /var/lib/apt/lists/*
# Prebuilt V release (the zip contains a top-level v/ directory).
RUN curl -fsSL "https://github.com/vlang/v/releases/download/${V_VERSION}/v_linux.zip" -o /tmp/v.zip \
 && unzip -q /tmp/v.zip -d /opt \
 && rm /tmp/v.zip \
 && /opt/v/v version
WORKDIR /src
COPY . .
# Build the whole src module, not just main.v: the handlers live in sibling files.
RUN VJOBS=1 /opt/v/v -prod -o /out/idmesh-console src

FROM ${BASE_IMAGE}
RUN apt-get update \
 && apt-get install -y --no-install-recommends ca-certificates tzdata passwd \
 && rm -rf /var/lib/apt/lists/* \
 && useradd --system --uid 10002 --home-dir /app --shell /usr/sbin/nologin idmesh \
 && mkdir -p /app && chown -R idmesh:idmesh /app
COPY --from=build /out/idmesh-console /usr/local/bin/idmesh-console
USER idmesh
WORKDIR /app
EXPOSE 8081
ENTRYPOINT ["idmesh-console"]
