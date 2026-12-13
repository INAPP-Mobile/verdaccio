# Verdaccio — Railway wrapper
#
# Upstream: verdaccio/verdaccio v7.2.0 (MIT), 18k+ stars. A lightweight
# private npm proxy registry: publish private packages, and proxy +
# cache npmjs.org so installs keep working through your own registry.
# Single Node service, no database — packages, cache and the htpasswd
# user file all live on one volume.
#
# Pin: manifest-list digest for the 7.2.0 tag (amd64 image
# sha256:19b7ba803861618d3bb212439ad47a7aed00305f307674edcac5d110032f99c0,
# arm64 sha256:85b332a5e95922be55431250eefc4bc40999c02d031cebcfccf297369cfbc3a8).
# Digest-only FROM (no tag): Railpack fails to detect a Dockerfile whose
# FROM carries both a tag and a digest, so the digest-only form is
# required for redeploys to keep building (proven 2026-11-05, TimeTagger).
#
# Why this wrapper exists: the stock image runs as uid 10001 and its
# default config allows anyone to register and publish, with anonymous
# read access. On Railway the volume mounts root-owned, so the stock
# user cannot write storage. This wrapper runs as root, generates the
# config from environment variables on every boot, seeds one admin
# account from the generated deploy-form password, and closes
# registration (max_users: -1) with authenticated-only read/publish.
#
# PORT: the entrypoint passes --listen http://0.0.0.0:$PORT on every
# boot, so Railway's injected PORT is honored and never hardcoded.
# VERDACCIO_PUBLIC_URL is derived from the live RAILWAY_PUBLIC_DOMAIN
# on every boot so tarball URLs in package metadata point at the real
# public domain (the first boot may run before a domain attaches).
#
# Persistence: /data/storage (packages + npmjs cache + registry db)
# and /data/htpasswd (bcrypt user file) on the Railway volume.
#
# Healthcheck is "/" — the web UI shell, 200 unauthenticated. (The
# natural probe /-/ping contains a hyphen, which Railway's
# healthcheckPath validator rejects.) No Docker HEALTHCHECK: Railway's
# external healthcheckPath is the probe.
#
# apache2-utils provides htpasswd for seeding the admin account with a
# bcrypt hash ($2y$, verified by upstream's auth-htpasswd plugin).

# Verdaccio v7.2.0
FROM docker.io/verdaccio/verdaccio@sha256:246ec50392b5c89f78fd1b8670d047d264ee1ea392963b1b970309e57ece8b5a

LABEL org.opencontainers.image.source="https://github.com/INAPP-Mobile/verdaccio"

USER root

RUN apk --no-cache add apache2-utils

ENV TZ=UTC \
    NODE_ENV=production

COPY entrypoint.sh /railway-entrypoint.sh
RUN chmod +x /railway-entrypoint.sh

EXPOSE 4873

ENTRYPOINT ["/railway-entrypoint.sh"]
