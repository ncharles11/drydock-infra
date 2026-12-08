# CNPG-compatible PostgreSQL 18 + TimescaleDB, linux/arm64 (architecture §8.5,
# Plan A, Decision Q-03). Built natively by .github/workflows/cnpg-timescaledb.yml.
#
# The base must be PostgreSQL >= 18.7: timescaledb-2-postgresql-18 2.32.2
# depends on postgresql-18 (>= 18.7). Bump PG_IMAGE and TIMESCALEDB_VERSION
# together (R-13) and update the image tag in the workflow.
ARG PG_IMAGE=ghcr.io/cloudnative-pg/postgresql:18.7-minimal-trixie@sha256:549fb90bb0f5ec531b2e26fb3181f94f616e57d3e9661437522f0532860672c9
FROM ${PG_IMAGE}

ARG TIMESCALEDB_VERSION=2.32.2~debian13-1807

USER root

# Timescale's apt repository (packagecloud), signed key in a dedicated keyring.
# curl and gnupg are only needed here and are purged in the same layer.
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends ca-certificates curl gnupg; \
    curl -fsSL https://packagecloud.io/timescale/timescaledb/gpgkey \
      | gpg --dearmor -o /usr/share/keyrings/timescaledb.gpg; \
    echo "deb [signed-by=/usr/share/keyrings/timescaledb.gpg] https://packagecloud.io/timescale/timescaledb/debian/ trixie main" \
      > /etc/apt/sources.list.d/timescaledb.list; \
    apt-get update; \
    apt-get install -y --no-install-recommends \
      "timescaledb-2-postgresql-18=${TIMESCALEDB_VERSION}" \
      "timescaledb-2-loader-postgresql-18=${TIMESCALEDB_VERSION}"; \
    apt-get purge -y --auto-remove curl gnupg; \
    rm -rf /var/lib/apt/lists/* /var/cache/apt/archives/*

# CNPG runs PostgreSQL as UID 26 (the base image's postgres user).
USER 26
