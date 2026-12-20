// idmesh console: server-rendered administration UI for an authority.
module main

import json2
import os
import veb

// UserRow is the admin API view of a user.
pub struct UserRow {
pub:
	fqid         string
	username     string
	display_name string
	email        string
	status       string
	mfa_enabled  bool
}

// ClientRow is the admin API view of a client.
pub struct ClientRow {
pub:
	client_id     string
	name          string
	redirect_uris []string
	scopes        []string
	require_mfa   bool
}

// PeerRow is the admin API view of a peer.
pub struct PeerRow {
pub:
	node_id   string
	url       string
	trust     string
	sync_mode string
	status    string
}

struct CreateUserBody {
	username     string
	display_name string
	email        string
	password     string
}

struct CreateClientBody {
	client_id     string
	name          string
	redirect_uris []string
	scopes        []string
}

struct AddPeerBody {
	node_id   string
	url       string
	trust     string
	sync_mode string
}

// App is the veb application state.
pub struct App {
pub mut:
	authority    AuthorityClient
	issued_token string
}

// Context is the veb request context.
pub struct Context {
	veb.Context
}

fn render_error(mut ctx Context, message string) veb.Result {
	return ctx.html(layout('Error', error_page(message)))
}

@['/'; get]
pub fn (mut app App) index(mut ctx Context) veb.Result {
	users := app.authority.get('/admin/v1/users') or {
		return render_error(mut ctx, err.msg())
	}
	clients := app.authority.get('/admin/v1/clients') or {
		return render_error(mut ctx, err.msg())
	}
	peers := app.authority.get('/admin/v1/peers') or {
		return render_error(mut ctx, err.msg())
	}
	user_count := json2.decode[[]UserRow](users, json2.DecoderOptions{}) or { []UserRow{} }.len
	client_count := json2.decode[[]ClientRow](clients, json2.DecoderOptions{}) or { []ClientRow{} }.len
	peer_count := json2.decode[[]PeerRow](peers, json2.DecoderOptions{}) or { []PeerRow{} }.len
	return ctx.html(page_dashboard('${user_count}', '${client_count}', '${peer_count}',
		app.authority.base_url))
}

@['/users'; get]
pub fn (mut app App) users_page(mut ctx Context) veb.Result {
	body := app.authority.get('/admin/v1/users') or {
		return render_error(mut ctx, err.msg())
	}
	rows := json2.decode[[]UserRow](body, json2.DecoderOptions{}) or {
		return render_error(mut ctx, err.msg())
	}
	return ctx.html(page_users(rows))
}

@['/users'; post]
pub fn (mut app App) users_create(mut ctx Context) veb.Result {
	body := json2.encode(CreateUserBody{
		username:     ctx.form['username'] or { '' }
		display_name: ctx.form['display_name'] or { '' }
		email:        ctx.form['email'] or { '' }
		password:     ctx.form['password'] or { '' }
	}, json2.EncoderOptions{})
	app.authority.post('/admin/v1/users', body) or {
		return render_error(mut ctx, err.msg())
	}
	return ctx.redirect('/users', veb.RedirectParams{
		typ: .see_other
	})
}

@['/clients'; get]
pub fn (mut app App) clients_page(mut ctx Context) veb.Result {
	body := app.authority.get('/admin/v1/clients') or {
		return render_error(mut ctx, err.msg())
	}
	rows := json2.decode[[]ClientRow](body, json2.DecoderOptions{}) or {
		return render_error(mut ctx, err.msg())
	}
	return ctx.html(page_clients(rows))
}

@['/clients'; post]
pub fn (mut app App) clients_create(mut ctx Context) veb.Result {
	redirect_uri := ctx.form['redirect_uri'] or { '' }
	scopes_raw := ctx.form['scopes'] or { '' }
	body := json2.encode(CreateClientBody{
		client_id:     ctx.form['client_id'] or { '' }
		name:          ctx.form['name'] or { '' }
		redirect_uris: if redirect_uri == '' { []string{} } else { [redirect_uri] }
		scopes:        if scopes_raw == '' { []string{} } else { scopes_raw.split(' ') }
	}, json2.EncoderOptions{})
	app.authority.post('/admin/v1/clients', body) or {
		return render_error(mut ctx, err.msg())
	}
	return ctx.redirect('/clients', veb.RedirectParams{
		typ: .see_other
	})
}

@['/peers'; get]
pub fn (mut app App) peers_page(mut ctx Context) veb.Result {
	body := app.authority.get('/admin/v1/peers') or {
		return render_error(mut ctx, err.msg())
	}
	rows := json2.decode[[]PeerRow](body, json2.DecoderOptions{}) or {
		return render_error(mut ctx, err.msg())
	}
	token := app.issued_token
	app.issued_token = ''
	return ctx.html(page_peers(rows, token))
}

@['/peers'; post]
pub fn (mut app App) peers_add(mut ctx Context) veb.Result {
	body := json2.encode(AddPeerBody{
		node_id:   ctx.form['node_id'] or { '' }
		url:       ctx.form['url'] or { '' }
		trust:     ctx.form['trust'] or { 'full' }
		sync_mode: ctx.form['sync_mode'] or { 'both' }
	}, json2.EncoderOptions{})
	app.authority.post('/admin/v1/peers', body) or {
		return render_error(mut ctx, err.msg())
	}
	return ctx.redirect('/peers', veb.RedirectParams{
		typ: .see_other
	})
}

@['/peers/token'; post]
pub fn (mut app App) peers_token(mut ctx Context) veb.Result {
	node_id := ctx.form['node_id'] or { '' }
	body := app.authority.post('/admin/v1/peers/${node_id}/token', '{}') or {
		return render_error(mut ctx, err.msg())
	}
	token := json2.decode[TokenRow](body, json2.DecoderOptions{}) or {
		return render_error(mut ctx, err.msg())
	}
	app.issued_token = token.peer_token
	return ctx.redirect('/peers', veb.RedirectParams{
		typ: .see_other
	})
}

struct TokenRow {
	peer_token string
	expires_at i64
}

@['/healthz'; get]
pub fn (app &App) healthz(mut ctx Context) veb.Result {
	return ctx.text('ok')
}

// ListenAddr is a parsed host:port.
struct ListenAddr {
	host string
	port int
}

fn parse_listen(value string) !ListenAddr {
	index := value.last_index(':') or { -1 }
	if index <= 0 {
		return error('idmesh: listen must be host:port')
	}
	port := value[index + 1..].int()
	if port <= 0 || port > 65535 {
		return error('idmesh: invalid port')
	}
	return ListenAddr{
		host: value[..index]
		port: port
	}
}

fn env_or(name string, fallback string) string {
	value := os.getenv(name)
	return if value == '' { fallback } else { value }
}

fn main() {
	authority_url := env_or('IDMESH_AUTHORITY_ADMIN_URL', 'http://127.0.0.1:8080')
	admin_token := os.getenv('IDMESH_ADMIN_TOKEN')
	listen := env_or('IDMESH_LISTEN', '127.0.0.1:8081')
	addr := parse_listen(listen) or {
		eprintln('idmesh-console: ${err.msg()}')
		exit(1)
	}
	mut app := &App{
		authority: new_authority_client(authority_url, admin_token)
	}
	println('idmesh-console: authority ${authority_url} listening on http://${addr.host}:${addr.port}')
	veb.run_at[App, Context](mut app, veb.RunParams{
		family: .ip
		host:   addr.host
		port:   addr.port
	}) or {
		eprintln('idmesh-console: ${err.msg()}')
		exit(1)
	}
}
