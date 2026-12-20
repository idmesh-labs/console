# idmesh-console

The web UI for an idmesh authority: administration today, login and account
pages next.

## Status

Working v1:

- Dashboard with user/client/peer counts
- Users: list and create
- Clients: list and create (the secret is shown once by the authority)
- Peers: list, add, and issue a peer token (shown once)
- Server-rendered HTML, no SPA build step
- Unit tests for the admin client and escaping; end-to-end verified against a
  running authority

Not yet: user login pages, MFA management, consent, audit view, account links
(these arrive with the matching authority endpoints).

## Layout

```
src/main.v              veb routes, forms, app bootstrap
src/pages.v             HTML layout and pages
src/authority_client.v  Admin API client (transport seam for tests)
src/authority_client_test.v
Dockerfile
```

## Run

The authority must be running. The console needs its admin URL and token:

```sh
# authority (in idmesh-authority)
v -o idmeshd cmd/idmeshd
IDMESH_ADMIN_TOKEN=change-me ./idmeshd

# console (in idmesh-console)
v run src/main.v
# open http://127.0.0.1:8081
```

Environment:

| Variable | Default | Meaning |
| --- | --- | --- |
| `IDMESH_AUTHORITY_ADMIN_URL` | `http://127.0.0.1:8080` | Authority base URL |
| `IDMESH_ADMIN_TOKEN` | empty | Bootstrap admin token (`X-Admin-Token`) |
| `IDMESH_LISTEN` | `127.0.0.1:8081` | Bind address |

## Docker

```sh
docker build -t idmesh/console .
docker run -p 8081:8081 \
  -e IDMESH_AUTHORITY_ADMIN_URL=http://authority:8080 \
  -e IDMESH_ADMIN_TOKEN=change-me idmesh/console
```

## Tests

```sh
v test src
```

## Documentation

- [Architecture](../docs/architecture.md)
- [Deployment](../docs/deployment.md)
- [Demo](../docs/demo.md)
