# console documentation

The administration UI for an idmesh authority: users, clients and peers,
rendered on the server with V and veb.

## Start here

- [README](../README.md) - environment variables, run, Docker, tests
- [`src/main.v`](../src/main.v) - routes and forms
- [`src/authority_client.v`](../src/authority_client.v) - Admin API client
  (transport seam for tests)
- [`src/pages.v`](../src/pages.v) - HTML layout and pages

## Pages

| Path | Purpose |
| --- | --- |
| `/` | Dashboard with user/client/peer counts |
| `/users` | List and create users |
| `/clients` | List and create relying clients |
| `/peers` | List peers, add one, issue a peer token |
| `/healthz` | Liveness |

## Configuration

`IDMESH_AUTHORITY_ADMIN_URL`, `IDMESH_ADMIN_TOKEN`, `IDMESH_LISTEN`.

## Tests

`v test src` (admin client with a mock transport, HTML escaping). The console
was also verified end to end against a running authority and inside Docker.

## Family

Authority: [authority](https://github.com/idmesh-labs/authority) ·
Docs: [idmesh](https://github.com/idmesh-labs/idmesh).
