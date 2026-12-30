# API reference

The console is a client of the authority's Admin API; it exposes its own small
HTTP surface to the browser. All mutating routes return `303 See Other` back to
the relevant list page with a flash message (secrets and generated passwords
are shown once).

## Console HTTP routes

| Method | Path | Body | Behaviour |
| --- | --- | --- | --- |
| GET | `/` | - | Dashboard: user/client/peer counts |
| GET | `/users` | - | User table + creation form + password actions |
| POST | `/users` | form: `username`, `name`, `avatar`, `email`, `password`, `additional_json` | Create user with `additional` object, 303 to `/users` |
| GET | `/users/{uid}/edit` | - | Edit form for one user (name, avatar, status, `additional` JSON) |
| POST | `/users/{uid}/edit` | form: `name`, `avatar`, `email`, `status`, `additional_json` | Update user, 303 to `/users` |
| POST | `/users/{uid}/delete` | - | Delete user, 303 to `/users` |
| POST | `/users/{uid}/password` | form: `mode=generate\|reset_link` | Generate a temporary password (shown once) or email a one-time reset link |
| GET | `/clients` | - | Client table + creation form |
| POST | `/clients` | form: `client_id`, `name`, `redirect_uri`, `scopes`, `require_mfa` | Create client (secret shown once), 303 to `/clients` |
| GET | `/clients/{client_id}/edit` | - | Edit form for one client |
| POST | `/clients/{client_id}/edit` | form: `name`, `redirect_uris`, `scopes`, `require_mfa` | Update client, 303 to `/clients` |
| POST | `/clients/{client_id}/delete` | - | Delete client, 303 to `/clients` |
| GET | `/peers` | - | Peer table, add form, last issued token |
| POST | `/peers` | form: `node_id`, `url`, `trust`, `sync_mode`, `outbound_token` | Add peer, 303 to `/peers` |
| POST | `/peers/token` | form: `node_id` | Issues a peer token, shown once |
| GET | `/peers/{node_id}/edit` | - | Edit form for one peer |
| POST | `/peers/{node_id}/edit` | form: `url`, `trust`, `sync_mode`, `push_transport`, `status` | Update peer, 303 to `/peers` |
| POST | `/peers/{node_id}/delete` | - | Remove peer and revoke its tokens, 303 to `/peers` |
| GET | `/healthz` | - | `ok` |

Errors render an HTML page with the authority's message (escaped).

## `AuthorityClient` (V)

```v
new_authority_client(base_url string, admin_token string) AuthorityClient
(client AuthorityClient) with_transport(transport AdminTransport) AuthorityClient
(client &AuthorityClient) get(path string) !string
(client &AuthorityClient) post(path string, body string) !string
(client &AuthorityClient) patch(path string, body string) !string
(client &AuthorityClient) delete(path string) !string
```

- Sends `X-Admin-Token` on every call.
- Non-2xx answers become an error carrying status and body.
- `AdminTransport` is the seam: `NetAdminTransport` in production, a mock in tests.

## Environment

| Variable | Default | Meaning |
| --- | --- | --- |
| `IDMESH_AUTHORITY_ADMIN_URL` | `http://127.0.0.1:8080` | Authority base URL |
| `IDMESH_ADMIN_TOKEN` | empty | Bootstrap admin token |
| `IDMESH_LISTEN` | `127.0.0.1:8081` | Bind address |

Note: `IDMESH_LISTEN` is shared with the authority. When running both processes
in the same shell, set it explicitly for each process (or use distinct config
files) so they do not bind the same port.

## Authority endpoints used

Users: `GET/POST /admin/v1/users`, `GET/PATCH/DELETE /admin/v1/users/{uid}`,
`POST /admin/v1/users/{uid}/password`.
Clients: `GET/POST /admin/v1/clients`, `GET/PATCH/DELETE /admin/v1/clients/{client_id}`.
Peers: `GET/POST /admin/v1/peers`, `GET/PATCH/DELETE /admin/v1/peers/{node_id}`,
`POST /admin/v1/peers/{node_id}/token`.
See the [authority API](https://idmesh-labs.github.io/authority/api.html).
