#!/bin/sh
# Verdaccio Railway entrypoint.
#
# - Generates /tmp/config.yaml from environment variables on every boot
#   (the config is never hand-edited inside the volume; change env vars
#   and redeploy instead).
# - Seeds the admin account into /data/htpasswd exactly once per volume
#   from ADMIN_PASSWORD (the generated deploy-form field). Later boots
#   leave the file alone, so password changes made in the web UI stick.
# - Registration is closed by default (max_users: -1) and read/publish
#   require authentication. Set VERDACCIO_MAX_USERS to a positive number
#   to let teammates register, or ANONYMOUS_READ=true for a public
#   read-only cache.
set -eu

PORT="${PORT:-4873}"
ADMIN_USERNAME="${ADMIN_USERNAME:-admin}"
MAX_USERS="${VERDACCIO_MAX_USERS:--1}"
UPLINK_URL="${UPLINK_URL:-https://registry.npmjs.org/}"
MAX_BODY_SIZE="${MAX_BODY_SIZE:-100mb}"
WEB_TITLE="${WEB_TITLE:-Verdaccio}"
PRIVATE_SCOPE="${PRIVATE_SCOPE:-}"

if [ "${ANONYMOUS_READ:-false}" = "true" ]; then
  ACCESS='$all'
else
  ACCESS='$authenticated'
fi

mkdir -p /data/storage
touch /data/htpasswd
chmod 600 /data/htpasswd

if ! grep -q "^${ADMIN_USERNAME}:" /data/htpasswd; then
  if [ -z "${ADMIN_PASSWORD:-}" ]; then
    echo "ADMIN_PASSWORD is not set and no admin account exists yet; refusing to start an open registry." >&2
    exit 1
  fi
  htpasswd -bnB "$ADMIN_USERNAME" "$ADMIN_PASSWORD" >> /data/htpasswd
  echo "Seeded admin account '${ADMIN_USERNAME}'."
fi

if [ -n "${RAILWAY_PUBLIC_DOMAIN:-}" ]; then
  export VERDACCIO_PUBLIC_URL="https://${RAILWAY_PUBLIC_DOMAIN}"
fi

# Optional private scope rule: packages under PRIVATE_SCOPE (e.g.
# @yourcompany) are never proxied to the uplink, which closes the
# dependency-confusion hole for that scope (upstream best practice).
PRIVATE_SCOPE_RULE=""
if [ -n "$PRIVATE_SCOPE" ]; then
  PRIVATE_SCOPE_RULE="  '${PRIVATE_SCOPE}/*':
    access: ${ACCESS}
    publish: \$authenticated
    unpublish: \$authenticated
"
fi

cat > /tmp/config.yaml <<EOF
storage: /data/storage
plugins: /verdaccio/plugins

web:
  title: ${WEB_TITLE}

auth:
  htpasswd:
    file: /data/htpasswd
    max_users: ${MAX_USERS}

uplinks:
  npmjs:
    url: ${UPLINK_URL}

packages:
${PRIVATE_SCOPE_RULE}  '@*/*':
    access: ${ACCESS}
    publish: \$authenticated
    unpublish: \$authenticated
    proxy: npmjs

  '**':
    access: ${ACCESS}
    publish: \$authenticated
    unpublish: \$authenticated
    proxy: npmjs

server:
  keepAliveTimeout: 60
  trustProxy: true
  hidePingLogs: true

max_body_size: ${MAX_BODY_SIZE}

middlewares:
  audit:
    enabled: true

log:
  type: stdout
  format: pretty
  level: http
EOF

echo "Starting Verdaccio on port ${PORT} (public URL: ${VERDACCIO_PUBLIC_URL:-unset}, max_users: ${MAX_USERS}, access: ${ACCESS})"
exec /opt/verdaccio/bin/verdaccio --config /tmp/config.yaml --listen "http://0.0.0.0:${PORT}"
