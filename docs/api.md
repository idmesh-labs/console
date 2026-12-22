# API reference

The console is a client of the authority's Admin API; it exposes its own small
HTTP surface to the browser.

## Console HTTP routes

| Method | Path | Body | Behaviour |
| --- | --- | --- | --- |
| GET | `/` | - | Dashboard: user/client/peer counts |
| GET | `/users` | - | User table + creation form |
| POST | `/users` | form: `username`, `display_name`, `email`, `password` | Calls the authority, 303 to `/users` |
| GET | `/clients` | - | Client table + creation form |
| POST | `/clients` | form: `client_id`, `name`, `redirect_uri`, `scopes` | 303 to `/clients` |
| GET | `/peers` | - | Peer table, add form, last issued token |
| POST | `/peers` | form: `node_id`, `url`, `trust`, `sync_mode` | 303 to `/peers` |
| POST | `/peers/token` | form: `node_id` | Issues a peer token, shown once |
| GET | `/healthz` | - | `ok` |

Errors render an HTML page with the authority's message (escaped).

## `AuthorityClient` (V)

```v
new_authority_client(base_url string, admin_token string) AuthorityClient
(client AuthorityClient) with_transport(transport HttpTransport) AuthorityClient
(client &AuthorityClient) get(path string) !string
(client &AuthorityClient) post(path string, body string) !string
```

- Sends `X-Admin-Token` on every call.
- Non-2xx answers become an error carrying status and body.
- `HttpTransport` is the seam: `NetTransport` in production, a mock in tests.

## Environment

| Variable | Default | Meaning |
| --- | --- | --- |
| `IDMESH_AUTHORITY_ADMIN_URL` | `http://127.0.0.1:8080` | Authority base URL |
| `IDMESH_ADMIN_TOKEN` | empty | Bootstrap admin token |
| `IDMESH_LISTEN` | `127.0.0.1:8081` | Bind address |

## Authority endpoints used

`GET /admin/v1/users`, `POST /admin/v1/users`,
`GET /admin/v1/clients`, `POST /admin/v1/clients`,
`GET /admin/v1/peers`, `POST /admin/v1/peers`,
`POST /admin/v1/peers/{node_id}/token`.
See the [authority API](https://idmesh-labs.github.io/authority/api.html).
