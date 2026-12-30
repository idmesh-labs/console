// idmesh console: server-rendered administration UI for an authority.
module main

import json2
import os
import veb

// UserRow is the admin API view of a user. `name` and `avatar` live in
// `additional` (a JSON object of user-defined attributes).
pub struct UserRow {
pub:
	uid         string
	fqid        string
	username    string
	email       string
	status      string
	mfa_enabled bool
	additional  map[string]json2.Any
}

fn row_name(row UserRow) string {
	val := row.additional['name'] or { json2.Any('') }
	return val.str()
}

fn row_avatar(row UserRow) string {
	val := row.additional['avatar'] or { json2.Any('') }
	return val.str()
}

// additional_json renders the additional object as editable JSON, keeping
// predefined name/avatar keys visible.
fn additional_json(row UserRow) string {
	return json2.encode(row.additional, json2.EncoderOptions{})
}

fn parse_additional_json(raw string) !map[string]json2.Any {
	trimmed := raw.trim_space()
	if trimmed == '' {
		return map[string]json2.Any{}
	}
	return json2.decode[map[string]json2.Any](trimmed, json2.DecoderOptions{})!
}

// ClientRow is the admin API view of a client.
pub struct ClientRow {
pub:
	client_id     string
	name          string
	redirect_uris []string
	scopes        []string
	require_mfa   bool
	client_secret string
}

// PeerRow is the admin API view of a peer.
pub struct PeerRow {
pub:
	node_id        string
	url            string
	trust          string
	sync_mode      string
	push_transport string
	status         string
	has_token      bool
}

struct CreateUserBody {
	username   string
	email      string
	password   string
	additional map[string]json2.Any
}

struct UpdateUserBody {
	email      string
	status     string
	additional map[string]json2.Any
}

struct PasswordBody {
	mode     string
	password string
}

struct CreateClientBody {
	client_id     string
	name          string
	redirect_uris []string
	scopes        []string
	require_mfa   bool
}

struct UpdateClientBody {
	name          string
	redirect_uris []string
	scopes        []string
	require_mfa   bool
}

struct AddPeerBody {
	node_id        string
	url            string
	trust          string
	sync_mode      string
	push_transport string
	outbound_token string
}

struct UpdatePeerBody {
	url            string
	trust          string
	sync_mode      string
	push_transport string
	status         string
}

struct TokenRow {
	peer_token string
	expires_at i64
}

struct GeneratedPasswordRow {
	password string
}

struct ResetLinkRow {
	sent bool
}

// App is the veb application state.
pub struct App {
pub mut:
	authority      AuthorityClient
	issued_token   string
	flash          string
	flash_kind     string
	generated_pass string
}

// Context is the veb request context.
pub struct Context {
	veb.Context
}

fn (mut app App) set_flash(kind string, message string) {
	app.flash = message
	app.flash_kind = kind
}

fn (mut app App) take_flash() (string, string) {
	message := app.flash
	kind := app.flash_kind
	app.flash = ''
	app.flash_kind = ''
	return message, kind
}

fn split_list(value string) []string {
	if value.trim_space() == '' {
		return []string{}
	}
	mut out := []string{}
	for part in value.split(' ') {
		trimmed := part.trim_space()
		if trimmed != '' {
			out << trimmed
		}
	}
	return out
}

fn (app &App) fetch(path string) !string {
	return app.authority.get(path)
}

fn decode_rows[T](body string) ![]T {
	return json2.decode[[]T](body, json2.DecoderOptions{})!
}

@['/'; get]
pub fn (mut app App) index(mut ctx Context) veb.Result {
	users := app.fetch('/admin/v1/users') or {
		return render_error(mut ctx, err.msg())
	}
	clients := app.fetch('/admin/v1/clients') or {
		return render_error(mut ctx, err.msg())
	}
	peers := app.fetch('/admin/v1/peers') or {
		return render_error(mut ctx, err.msg())
	}
	user_count := decode_rows[UserRow](users) or { []UserRow{} }.len
	client_count := decode_rows[ClientRow](clients) or { []ClientRow{} }.len
	peer_count := decode_rows[PeerRow](peers) or { []PeerRow{} }.len
	message, kind := app.take_flash()
	return ctx.html(page_dashboard('${user_count}', '${client_count}', '${peer_count}',
		app.authority.base_url) + flash_html(kind, html_escape(message)))
}

// --- users CRUD ---

@['/users'; get]
pub fn (mut app App) users_page(mut ctx Context) veb.Result {
	body := app.fetch('/admin/v1/users') or {
		return render_error(mut ctx, err.msg())
	}
	rows := decode_rows[UserRow](body) or {
		return render_error(mut ctx, err.msg())
	}
	mut message, mut kind := app.take_flash()
	if app.generated_pass != '' {
		generated := app.generated_pass
		app.generated_pass = ''
		message = 'Generated password (shown once): <code>${html_escape(generated)}</code>'
		kind = 'info'
	}
	return ctx.html(page_users(rows, message, kind))
}

fn form_additional(ctx Context) !(map[string]json2.Any, string) {
	mut additional := parse_additional_json(ctx.form['additional_json'] or { '' })!
	name := ctx.form['name'] or { '' }
	avatar := ctx.form['avatar'] or { '' }
	if name != '' {
		additional['name'] = json2.Any(name)
	}
	additional['avatar'] = json2.Any(avatar)
	return additional, name
}

@['/users'; post]
pub fn (mut app App) users_create(mut ctx Context) veb.Result {
	additional, _ := form_additional(ctx) or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/users', veb.RedirectParams{ typ: .see_other })
	}
	body := json2.encode(CreateUserBody{
		username:   ctx.form['username'] or { '' }
		email:      ctx.form['email'] or { '' }
		password:   ctx.form['password'] or { '' }
		additional: additional
	}, json2.EncoderOptions{})
	app.authority.post('/admin/v1/users', body) or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/users', veb.RedirectParams{ typ: .see_other })
	}
	app.set_flash('info', 'User created.')
	return ctx.redirect('/users', veb.RedirectParams{ typ: .see_other })
}

@['/users/:uid/edit'; get]
pub fn (mut app App) users_edit_page(mut ctx Context, uid string) veb.Result {
	body := app.fetch('/admin/v1/users/${uid}') or {
		return render_error(mut ctx, err.msg())
	}
	row := json2.decode[UserRow](body, json2.DecoderOptions{}) or {
		return render_error(mut ctx, err.msg())
	}
	message, kind := app.take_flash()
	return ctx.html(page_edit_user(row, message, kind))
}

@['/users/:uid/edit'; post]
pub fn (mut app App) users_update(mut ctx Context, uid string) veb.Result {
	additional, _ := form_additional(ctx) or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/users/${uid}/edit', veb.RedirectParams{ typ: .see_other })
	}
	body := json2.encode(UpdateUserBody{
		email:      ctx.form['email'] or { '' }
		status:     ctx.form['status'] or { 'active' }
		additional: additional
	}, json2.EncoderOptions{})
	app.authority.patch('/admin/v1/users/${uid}', body) or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/users/${uid}/edit', veb.RedirectParams{ typ: .see_other })
	}
	app.set_flash('info', 'User updated.')
	return ctx.redirect('/users', veb.RedirectParams{ typ: .see_other })
}

@['/users/:uid/delete'; post]
pub fn (mut app App) users_delete(mut ctx Context, uid string) veb.Result {
	app.authority.delete('/admin/v1/users/${uid}') or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/users', veb.RedirectParams{ typ: .see_other })
	}
	app.set_flash('info', 'User deleted.')
	return ctx.redirect('/users', veb.RedirectParams{ typ: .see_other })
}

@['/users/:uid/password'; post]
pub fn (mut app App) users_password(mut ctx Context, uid string) veb.Result {
	mode := ctx.form['mode'] or { 'generate' }
	body := json2.encode(PasswordBody{ mode: mode }, json2.EncoderOptions{})
	resp := app.authority.post('/admin/v1/users/${uid}/password', body) or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/users', veb.RedirectParams{ typ: .see_other })
	}
	if mode == 'generate' {
		generated := json2.decode[GeneratedPasswordRow](resp, json2.DecoderOptions{}) or {
			return render_error(mut ctx, err.msg())
		}
		app.generated_pass = generated.password
		app.set_flash('', '')
	} else {
		app.set_flash('info', "Password reset link sent to the user's email address.")
	}
	return ctx.redirect('/users', veb.RedirectParams{ typ: .see_other })
}

// --- clients CRUD ---

@['/clients'; get]
pub fn (mut app App) clients_page(mut ctx Context) veb.Result {
	body := app.fetch('/admin/v1/clients') or {
		return render_error(mut ctx, err.msg())
	}
	rows := decode_rows[ClientRow](body) or {
		return render_error(mut ctx, err.msg())
	}
	mut message, mut kind := app.take_flash()
	if app.issued_token != '' {
		secret := app.issued_token
		app.issued_token = ''
		message = 'Client secret (shown once): <code>${html_escape(secret)}</code>'
		kind = 'info'
	}
	return ctx.html(page_clients(rows, message, kind))
}

@['/clients'; post]
pub fn (mut app App) clients_create(mut ctx Context) veb.Result {
	redirect_uri := ctx.form['redirect_uri'] or { '' }
	body := json2.encode(CreateClientBody{
		client_id:     ctx.form['client_id'] or { '' }
		name:          ctx.form['name'] or { '' }
		redirect_uris: if redirect_uri == '' { []string{} } else { [redirect_uri] }
		scopes:        split_list(ctx.form['scopes'] or { '' })
		require_mfa:   (ctx.form['require_mfa'] or { '' }) == 'true'
	}, json2.EncoderOptions{})
	resp := app.authority.post('/admin/v1/clients', body) or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/clients', veb.RedirectParams{ typ: .see_other })
	}
	created := json2.decode[ClientRow](resp, json2.DecoderOptions{}) or { ClientRow{} }
	app.issued_token = created.client_secret
	return ctx.redirect('/clients', veb.RedirectParams{ typ: .see_other })
}

@['/clients/:client_id/edit'; get]
pub fn (mut app App) clients_edit_page(mut ctx Context, client_id string) veb.Result {
	body := app.fetch('/admin/v1/clients/${client_id}') or {
		return render_error(mut ctx, err.msg())
	}
	row := json2.decode[ClientRow](body, json2.DecoderOptions{}) or {
		return render_error(mut ctx, err.msg())
	}
	message, kind := app.take_flash()
	return ctx.html(page_edit_client(row, message, kind))
}

@['/clients/:client_id/edit'; post]
pub fn (mut app App) clients_update(mut ctx Context, client_id string) veb.Result {
	body := json2.encode(UpdateClientBody{
		name:          ctx.form['name'] or { '' }
		redirect_uris: split_list(ctx.form['redirect_uris'] or { '' })
		scopes:        split_list(ctx.form['scopes'] or { '' })
		require_mfa:   (ctx.form['require_mfa'] or { '' }) == 'true'
	}, json2.EncoderOptions{})
	app.authority.patch('/admin/v1/clients/${client_id}', body) or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/clients/${client_id}/edit', veb.RedirectParams{ typ: .see_other })
	}
	app.set_flash('info', 'Client updated.')
	return ctx.redirect('/clients', veb.RedirectParams{ typ: .see_other })
}

@['/clients/:client_id/delete'; post]
pub fn (mut app App) clients_delete(mut ctx Context, client_id string) veb.Result {
	app.authority.delete('/admin/v1/clients/${client_id}') or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/clients', veb.RedirectParams{ typ: .see_other })
	}
	app.set_flash('info', 'Client deleted.')
	return ctx.redirect('/clients', veb.RedirectParams{ typ: .see_other })
}

// --- peers CRUD ---

@['/peers'; get]
pub fn (mut app App) peers_page(mut ctx Context) veb.Result {
	body := app.fetch('/admin/v1/peers') or {
		return render_error(mut ctx, err.msg())
	}
	rows := decode_rows[PeerRow](body) or {
		return render_error(mut ctx, err.msg())
	}
	token := app.issued_token
	app.issued_token = ''
	message, kind := app.take_flash()
	return ctx.html(page_peers(rows, token, message, kind))
}

@['/peers'; post]
pub fn (mut app App) peers_add(mut ctx Context) veb.Result {
	body := json2.encode(AddPeerBody{
		node_id:        ctx.form['node_id'] or { '' }
		url:            ctx.form['url'] or { '' }
		trust:          ctx.form['trust'] or { 'full' }
		sync_mode:      ctx.form['sync_mode'] or { 'both' }
		push_transport: 'ws'
		outbound_token: ctx.form['outbound_token'] or { '' }
	}, json2.EncoderOptions{})
	app.authority.post('/admin/v1/peers', body) or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/peers', veb.RedirectParams{ typ: .see_other })
	}
	app.set_flash('info', 'Peer added.')
	return ctx.redirect('/peers', veb.RedirectParams{ typ: .see_other })
}

@['/peers/token'; post]
pub fn (mut app App) peers_token(mut ctx Context) veb.Result {
	node_id := ctx.form['node_id'] or { '' }
	body := app.authority.post('/admin/v1/peers/${node_id}/token', '{}') or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/peers', veb.RedirectParams{ typ: .see_other })
	}
	token := json2.decode[TokenRow](body, json2.DecoderOptions{}) or {
		return render_error(mut ctx, err.msg())
	}
	app.issued_token = token.peer_token
	return ctx.redirect('/peers', veb.RedirectParams{ typ: .see_other })
}

@['/peers/:node_id/edit'; get]
pub fn (mut app App) peers_edit_page(mut ctx Context, node_id string) veb.Result {
	body := app.fetch('/admin/v1/peers/${node_id}') or {
		return render_error(mut ctx, err.msg())
	}
	row := json2.decode[PeerRow](body, json2.DecoderOptions{}) or {
		return render_error(mut ctx, err.msg())
	}
	message, kind := app.take_flash()
	return ctx.html(page_edit_peer(row, message, kind))
}

@['/peers/:node_id/edit'; post]
pub fn (mut app App) peers_update(mut ctx Context, node_id string) veb.Result {
	body := json2.encode(UpdatePeerBody{
		url:            ctx.form['url'] or { '' }
		trust:          ctx.form['trust'] or { 'full' }
		sync_mode:      ctx.form['sync_mode'] or { 'both' }
		push_transport: ctx.form['push_transport'] or { 'ws' }
		status:         ctx.form['status'] or { '' }
	}, json2.EncoderOptions{})
	app.authority.patch('/admin/v1/peers/${node_id}', body) or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/peers/${node_id}/edit', veb.RedirectParams{ typ: .see_other })
	}
	app.set_flash('info', 'Peer updated.')
	return ctx.redirect('/peers', veb.RedirectParams{ typ: .see_other })
}

@['/peers/:node_id/delete'; post]
pub fn (mut app App) peers_delete(mut ctx Context, node_id string) veb.Result {
	app.authority.delete('/admin/v1/peers/${node_id}') or {
		app.set_flash('error', html_escape(err.msg()))
		return ctx.redirect('/peers', veb.RedirectParams{ typ: .see_other })
	}
	app.set_flash('info', 'Peer removed and its tokens revoked.')
	return ctx.redirect('/peers', veb.RedirectParams{ typ: .see_other })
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
