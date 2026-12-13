# Verdaccio

[![Deploy on Railway](https://railway.app/button.svg)](https://railway.com/deploy/verdaccio-2?utm_campaign=verdaccio)

![Verdaccio web UI](assets/verdaccio-screenshot.jpg)

*Screenshot: upstream Verdaccio project.*

Verdaccio is a lightweight private npm proxy registry (18k+ GitHub stars, MIT). Publish your own private packages, and proxy + cache npmjs.org so `npm install` keeps working through your own registry — faster CI installs, and immunity to an upstream outage or an unpublished dependency. One click deploys it as a single service with a generated admin password, registration closed, and authenticated-only read/publish.

## Deploy and Host

This template wraps the official upstream image (`verdaccio/verdaccio` v7.2.0), pinned by digest. The stock image runs as a non-root user that cannot write Railway's root-owned volume, and its default config lets anyone register and publish — this wrapper runs as root, generates the config from environment variables on every boot, seeds one admin account, and closes registration.

What gets deployed:

- **Verdaccio** — single Node service, image pinned by digest, volume at `/data` (packages, npmjs cache, user file)
- **One generated form field** — the admin password (`ADMIN_PASSWORD`, username `admin`)
- **Closed by default** — registration disabled (`max_users: -1`), read and publish require authentication
- **Boot-derived wiring** — Railway's injected `$PORT` is honored and the public URL is derived from `RAILWAY_PUBLIC_DOMAIN` on every boot, so tarball URLs in package metadata match your domain

### Using your registry

```bash
# log in (username: admin, password: the generated ADMIN_PASSWORD)
npm login --auth-type=legacy --registry https://your-domain.up.railway.app/

# publish a private package
npm publish --registry https://your-domain.up.railway.app/

# install through your registry (private packages + cached npmjs packages)
npm install --registry https://your-domain.up.railway.app/
```

For CI, create a token by logging in once and copying the `_authToken` for your registry host from `~/.npmrc`, then set it as a CI secret. To let teammates register their own accounts, set `VERDACCIO_MAX_USERS` to a positive number and redeploy; set it back to `-1` to close registration again.

## Why Deploy

- **Private packages without a paid npm org** — publish `@yourcompany/*` to your own registry and install it anywhere with a token.
- **A cache in front of npmjs.org** — CI installs hit your registry, which keeps a local copy of every tarball.
- **Secure defaults** — generated admin password, closed registration, authenticated read/publish; the stock image's open defaults never ship.
- **Pinned and verified** — digest-pinned image, e2e-tested on the real one-click install path (publish + install round-trip).
- **Your data, MIT** — packages and cache on your volume, no vendor lock-in.

## Common Use Cases

- **Internal libraries** — share code across projects and teams without publishing publicly.
- **CI caching** — one warm cache for every pipeline instead of cold installs from npmjs.
- **Release-candidate testing** — publish an RC, install it in a real project, delete it, without burning a public version number.
- **Dependency-confusion guard** — set `PRIVATE_SCOPE=@yourcompany` and that scope is never proxied to npmjs.

## Configuration

| Variable | Value | Notes |
| --- | --- | --- |
| `ADMIN_PASSWORD` | `${{secret(16)}}` | Password for the admin user `admin`. Generated once — keep it safe. Seeded into the volume on first boot; later changes in the web UI stick. |
| `ADMIN_USERNAME` | `admin` | Optional override for the seeded admin username (simple names only). |
| `VERDACCIO_MAX_USERS` | `-1` | Registration cap. `-1` closes registration; set a positive number to let teammates register, then close it again. |
| `ANONYMOUS_READ` | `false` | Set `true` for a public read-only cache (publish still requires authentication). |
| `PRIVATE_SCOPE` | *(unset)* | e.g. `@yourcompany` — packages under this scope are never proxied to the uplink. |
| `UPLINK_URL` | `https://registry.npmjs.org/` | Upstream registry to proxy and cache. |
| `MAX_BODY_SIZE` | `100mb` | Largest publish payload accepted (upstream default is 10mb). |
| `WEB_TITLE` | `Verdaccio` | Web UI title. |

Baked internals: storage `/data/storage`, user file `/data/htpasswd` (bcrypt), audit middleware on, proxy trust on, ping logs hidden, timezone UTC. The config file is generated from these variables on every boot — change variables and redeploy rather than editing files in the volume. Storage grows with every cached upstream tarball, not only your own publishes; watch the volume size on a busy CI.

### Deployment Dependencies

| Setting | Value |
| --- | --- |
| Runtime | Node.js (official Verdaccio image, Alpine) |
| Plan | Hobby or above; one service, one volume, well under 200 MB RAM at idle |
| Port | Railway's injected `$PORT`, honored on every boot |
| Persistence | Volume `/data` — packages, npmjs cache, registry db, user file |
| Healthcheck | `GET /` (web UI shell, unauthenticated) |
| Upstream | `verdaccio/verdaccio` v7.2.0, MIT |
