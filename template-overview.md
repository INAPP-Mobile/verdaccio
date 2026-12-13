# Deploy and Host

[![Deploy on Railway](https://railway.app/button.svg)](https://railway.com/deploy/verdaccio-2?utm_campaign=verdaccio)

![Verdaccio web UI](https://raw.githubusercontent.com/INAPP-Mobile/verdaccio/main/assets/verdaccio-screenshot.jpg)

Verdaccio is a lightweight private npm proxy registry (18k+ GitHub stars, MIT). Publish your own private packages, and proxy + cache npmjs.org so installs keep working through your own registry. One click deploys it as a single service with a generated admin password, registration closed, and authenticated-only read/publish.

## About Hosting

This template wraps the official upstream image (`verdaccio/verdaccio` v7.2.0), pinned by digest. The stock image runs as a non-root user that cannot write Railway's root-owned volume, and its default config lets anyone register and publish — this wrapper runs as root, generates the config from environment variables on every boot, seeds one admin account, and closes registration.

What gets deployed:

- **Verdaccio** — single Node service, image pinned by digest, volume at `/data` (packages, npmjs cache, user file)
- **One generated form field** — the admin password (`ADMIN_PASSWORD`, username `admin`)
- **Closed by default** — registration disabled, read and publish require authentication
- **Boot-derived wiring** — Railway's injected `$PORT` is honored and the public URL is derived from `RAILWAY_PUBLIC_DOMAIN` on every boot, so tarball URLs match your domain

Log in with `npm login --auth-type=legacy --registry https://your-domain.up.railway.app/` (username `admin`), then publish and install through your registry. For CI, copy the `_authToken` for your registry host from `~/.npmrc` into a CI secret.

## Why Deploy

- **Private packages without a paid npm org** — publish `@yourcompany/*` to your own registry and install it anywhere with a token.
- **A cache in front of npmjs.org** — CI installs hit your registry, which keeps a local copy of every tarball; faster builds and immunity to an upstream outage or unpublished dependency.
- **Secure defaults** — generated admin password, closed registration, authenticated read/publish; the stock image's open defaults never ship.
- **Pinned and verified** — digest-pinned image, e2e-tested on the real one-click install path (publish + install round-trip).
- **Your data, MIT** — packages and cache on your volume, no vendor lock-in.

## Common Use Cases

- **Internal libraries** — share code across projects and teams without publishing publicly.
- **CI caching** — one warm cache for every pipeline instead of cold installs from npmjs.
- **Release-candidate testing** — publish an RC, install it in a real project, delete it, without burning a public version number.
- **Dependency-confusion guard** — set `PRIVATE_SCOPE=@yourcompany` and that scope is never proxied to npmjs.

## Dependencies for

| Setting | Value |
| --- | --- |
| Runtime | Node.js (official Verdaccio image, Alpine) |
| Plan | Hobby or above; one service, one volume, well under 200 MB RAM at idle |
| Port | Railway's injected `$PORT`, honored on every boot |
| Persistence | Volume `/data` — packages, npmjs cache, registry db, user file |
| Healthcheck | `GET /` (web UI shell, unauthenticated) |
| Upstream | `verdaccio/verdaccio` v7.2.0, MIT |

| Variable | Value | Notes |
| --- | --- | --- |
| `ADMIN_PASSWORD` | `${{secret(16)}}` | Password for the admin user `admin`. Generated once — keep it safe. |
| `ADMIN_USERNAME` | `admin` | Optional override for the seeded admin username. |
| `VERDACCIO_MAX_USERS` | `-1` | Registration cap; `-1` closed, positive lets teammates register. |
| `ANONYMOUS_READ` | `false` | `true` makes it a public read-only cache (publish stays authenticated). |
| `PRIVATE_SCOPE` | *(unset)* | e.g. `@yourcompany` — that scope is never proxied to the uplink. |
| `UPLINK_URL` | `https://registry.npmjs.org/` | Upstream registry to proxy and cache. |
| `MAX_BODY_SIZE` | `100mb` | Largest publish payload accepted. |
| `WEB_TITLE` | `Verdaccio` | Web UI title. |

Baked internals: storage `/data/storage`, bcrypt user file `/data/htpasswd`, audit middleware on, proxy trust on, config generated from variables on every boot. Storage grows with every cached tarball — watch the volume size on a busy CI.

### Deployment Dependencies

- Verdaccio source code and v7.2.0 release notes (verdaccio/verdaccio)
- Official container image and configuration documentation (verdaccio.org)
- A Railway volume for packages, cache, and the user file
- npm, yarn, or pnpm on the client side
