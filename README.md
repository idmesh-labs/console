# idmesh-console

The web UI for an idmesh authority: user login, consent, account settings, MFA
management, linked accounts, and administration (users, clients, peers, trust
bundle, plugins, audit).

**Status: Phase 1 skeleton.** A minimal veb app with `/` and `/healthz`.

## Stack

- V + veb (server-rendered HTML, small amounts of vanilla JS)
- Talks to the authority Admin API with a scoped service token
- No SPA build step; pages are rendered on the server

## Run

```sh
v run src/main.v
# http://127.0.0.1:8081
```

## Docker

```sh
docker build -t idmesh/console .
docker run -p 8081:8081 idmesh/console
```

## Planned pages

| Area | Pages |
| --- | --- |
| Login | first factor, MFA challenge, magic link, OTP, passkey, consent |
| Account | profile, credentials, MFA factors, sessions, linked accounts |
| Admin | users, clients, peers, trust bundle, plugins, audit, settings |
| Demo | seeded users and a visible demo banner |

## Documentation

- [Architecture](../docs/architecture.md)
- [Deployment](../docs/deployment.md)
- [Demo](../docs/demo.md)
