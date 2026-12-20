// Server-rendered HTML pages.
module main

// html_escape escapes text for HTML element and attribute contexts.
pub fn html_escape(value string) string {
	return value.replace_each(['&', '&amp;', '<', '&lt;', '>', '&gt;', '"', '&quot;', "'", '&#39;'])
}

fn layout(title string, body string) string {
	return '<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${html_escape(title)} · idmesh console</title>
<style>
:root{color-scheme:light dark}
body{font:15px/1.5 system-ui,sans-serif;max-width:980px;margin:2rem auto;padding:0 1rem}
nav a{margin-right:1rem}
table{border-collapse:collapse;width:100%;margin:1rem 0}
th,td{border:1px solid rgba(128,128,128,.35);padding:.45rem .6rem;text-align:left;vertical-align:top}
th{background:rgba(128,128,128,.12)}
input,button,select{padding:.45rem .6rem;margin:.2rem .2rem .2rem 0}
.error{color:#b00020;white-space:pre-wrap}
.card{border:1px solid rgba(128,128,128,.35);border-radius:8px;padding:1rem;margin:1rem 0}
.mono{font-family:ui-monospace,monospace;word-break:break-all}
</style></head><body>
<nav><a href="/">Dashboard</a><a href="/users">Users</a><a href="/clients">Clients</a><a href="/peers">Peers</a></nav>
<h1>${html_escape(title)}</h1>
${body}
</body></html>'
}

fn error_page(message string) string {
	return '<p class="error">${html_escape(message)}</p><p><a href="/">Back</a></p>'
}

// page_dashboard renders counts and the node summary.
pub fn page_dashboard(users string, clients string, peers string, node_url string) string {
	return layout('Dashboard', '<div class="card">
<p>Authority: <span class="mono">${html_escape(node_url)}</span></p>
<ul>
<li>Users: ${users}</li>
<li>Clients: ${clients}</li>
<li>Peers: ${peers}</li>
</ul>
<p>Manage them from the Users, Clients and Peers pages.</p>
</div>')
}

// page_users renders the user table and the creation form.
pub fn page_users(rows []UserRow) string {
	mut table := '<table><tr><th>FQID</th><th>Username</th><th>Name</th><th>Email</th><th>Status</th><th>MFA</th></tr>'
	for row in rows {
		table += '<tr><td>${html_escape(row.fqid)}</td><td>${html_escape(row.username)}</td><td>${html_escape(row.display_name)}</td><td>${html_escape(row.email)}</td><td>${html_escape(row.status)}</td><td>${if row.mfa_enabled { 'yes' } else { 'no' }}</td></tr>'
	}
	table += '</table>'
	return layout('Users', table + '<div class="card"><h2>New user</h2>
<form method="post" action="/users">
<input name="username" placeholder="Username" required>
<input name="display_name" placeholder="Display name">
<input name="email" type="email" placeholder="Email">
<input name="password" type="password" placeholder="Password" required>
<button type="submit">Create user</button>
</form></div>')
}

// page_clients renders the client table and the creation form.
pub fn page_clients(rows []ClientRow) string {
	mut table := '<table><tr><th>Client ID</th><th>Name</th><th>Redirect URIs</th><th>Scopes</th><th>MFA</th></tr>'
	for row in rows {
		table += '<tr><td>${html_escape(row.client_id)}</td><td>${html_escape(row.name)}</td><td class="mono">${html_escape(row.redirect_uris.join(' '))}</td><td>${html_escape(row.scopes.join(' '))}</td><td>${if row.require_mfa { 'yes' } else { 'no' }}</td></tr>'
	}
	table += '</table>'
	return layout('Clients', table + '<div class="card"><h2>New client</h2>
<form method="post" action="/clients">
<input name="client_id" placeholder="client_id" required>
<input name="name" placeholder="Display name">
<input name="redirect_uri" placeholder="http://system/callback" required>
<input name="scopes" placeholder="openid profile (optional)">
<button type="submit">Create client</button>
</form></div>')
}

// page_peers renders the peer table, the add form and the token action.
pub fn page_peers(rows []PeerRow, issued_token string) string {
	mut table := '<table><tr><th>Node</th><th>URL</th><th>Trust</th><th>Sync</th><th>Status</th><th></th></tr>'
	for row in rows {
		table += '<tr><td>${html_escape(row.node_id)}</td><td class="mono">${html_escape(row.url)}</td><td>${html_escape(row.trust)}</td><td>${html_escape(row.sync_mode)}</td><td>${html_escape(row.status)}</td><td><form method="post" action="/peers/token"><input type="hidden" name="node_id" value="${html_escape(row.node_id)}"><button type="submit">New token</button></form></td></tr>'
	}
	table += '</table>'
	token_html := if issued_token == '' {
		''
	} else {
		'<div class="card"><h2>Peer token (shown once)</h2><p class="mono">${html_escape(issued_token)}</p></div>'
	}
	return layout('Peers', token_html + table + '<div class="card"><h2>Add peer</h2>
<form method="post" action="/peers">
<input name="node_id" placeholder="idm:s2.corp" required>
<input name="url" placeholder="http://10.20.30.41:8080" required>
<select name="trust"><option value="full">full</option><option value="limited">limited</option></select>
<select name="sync_mode"><option value="both">both</option><option value="pull">pull</option><option value="push">push</option></select>
<button type="submit">Add peer</button>
</form></div>')
}
