# idmesh-console

The web UI for an idmesh authority: full CRUD administration with a clean,
server-rendered interface (no SPA build step).

## Status

v2 core implemented and tested:

- Dashboard with live user/client/peer counts and authority endpoint
- Users: create, view/edit, delete, generate a temporary password (shown once),
  or email a one-time password-reset link; editable `additional` JSON data with
  predefined `name` and `avatar` keys and an avatar preview
- Clients: create (secret shown once), view/edit, delete
- Peers: add (with optional sealed outbound token), view/edit, delete,
  issue a peer token (shown once)
- Modern editorial SaaS styling: sidebar navigation, semantic status badges,
  responsive tables and forms, flash feedback, confirmations on delete
- All user-provided values are HTML-escaped; unit tests cover the admin client
  and page rendering

Not yet: user login pages, MFA management, consent, audit view, account links.

## Layout

```
src/main.v              veb routes, forms, app bootstrap
src/pages.v             design system, layout and CRUD pages
src/authority_client.v  Admin API client (GET/POST/PATCH/DELETE, transport seam)
src/authority_client_test.v
Dockerfile
```

## Run

The authority must be running (V or Go authority with the CRUD admin endpoints).
The console needs its admin URL and token:

```sh
# authority (in authority or authority-go)
IDMESH_ADMIN_TOKEN=change-me ./idmeshd

# console (in idmesh-console)
v run src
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

- [API reference](docs/api.md)
- [Architecture](../docs/architecture.md)
- [Deployment](../docs/deployment.md)
- [Demo](../docs/demo.md)
