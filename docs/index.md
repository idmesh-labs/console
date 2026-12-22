# console documentation

The administration UI for an idmesh authority: users, clients and peers,
rendered on the server with V and veb.

- [API reference](api.md) - console routes, Admin API client and environment
- [Repository README](https://github.com/idmesh-labs/console/blob/main/README.md)
- [`src/main.v`](https://github.com/idmesh-labs/console/blob/main/src/main.v) -
  routes and forms
- [`src/authority_client.v`](https://github.com/idmesh-labs/console/blob/main/src/authority_client.v) -
  Admin API client (transport seam for tests)
- [`src/pages.v`](https://github.com/idmesh-labs/console/blob/main/src/pages.v) -
  HTML layout and pages

## Pages

| Path | Purpose |
| --- | --- |
| `/` | Dashboard with user/client/peer counts |
| `/users` | List and create users |
| `/clients` | List and create relying clients |
| `/peers` | List peers, add one, issue a peer token |
| `/healthz` | Liveness |

## Tests

`v test src` (admin client with a mock transport, HTML escaping). The console
was also verified end to end against a running authority and inside Docker.

## Family

Authority: [authority](https://idmesh-labs.github.io/authority/) ·
Docs: [idmesh](https://idmesh-labs.github.io/idmesh/).
