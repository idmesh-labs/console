// Server-rendered HTML pages and the console design system.
module main

import net.urllib
import veb

// html_escape escapes text for HTML element and attribute contexts.
pub fn html_escape(value string) string {
	return value.replace_each(['&', '&amp;', '<', '&lt;', '>', '&gt;', '"', '&quot;', "'", '&#39;'])
}

fn active_nav(path string) string {
	return if path == '/' { 'nav-home' } else { path.trim_left('/') }
}

fn nav_link(href string, label string, icon string, current string) string {
	key := href.trim_left('/')
	cls := if key == current { 'nav-link active' } else { 'nav-link' }
	aria := if key == current { ' aria-current="page"' } else { '' }
	return '<a class="${cls}" href="${href}"${aria}><span class="nav-icon" aria-hidden="true">${icon}</span><span>${label}</span></a>'
}

// Inline SVG icons keep the console free of font/codepage dependencies.
const icon_dashboard = '<svg viewBox="0 0 20 20" width="16" height="16" fill="none" stroke="currentColor" stroke-width="1.6"><rect x="2.5" y="2.5" width="6" height="6" rx="1.3"/><rect x="11.5" y="2.5" width="6" height="6" rx="1.3"/><rect x="2.5" y="11.5" width="6" height="6" rx="1.3"/><rect x="11.5" y="11.5" width="6" height="6" rx="1.3"/></svg>'
const icon_users = '<svg viewBox="0 0 20 20" width="16" height="16" fill="none" stroke="currentColor" stroke-width="1.6"><circle cx="7.5" cy="6.5" r="2.8"/><path d="M2.5 16.5c0-2.8 2.2-4.5 5-4.5s5 1.7 5 4.5"/><path d="M13.5 4.2a2.6 2.6 0 010 4.6M14 12.2c2.1.3 3.5 1.8 3.5 4.3"/></svg>'
const icon_clients = '<svg viewBox="0 0 20 20" width="16" height="16" fill="none" stroke="currentColor" stroke-width="1.6"><rect x="2.5" y="3.5" width="15" height="13" rx="2"/><path d="M2.5 7.5h15M6 5.5h.01M8.5 5.5h.01"/></svg>'
const icon_peers = '<svg viewBox="0 0 20 20" width="16" height="16" fill="none" stroke="currentColor" stroke-width="1.6"><path d="M3 7h11m0 0l-3-3m3 3l-3 3M17 13H6m0 0l3-3m-3 3l3 3"/></svg>'

fn layout(title string, body string, flash string, node_url string) string {
	current := active_nav(title)
	// Map page titles back to navigation keys for active highlighting.
	section := if title.starts_with('Users') {
		'users'
	} else if title.starts_with('Clients') {
		'clients'
	} else if title.starts_with('Peers') {
		'peers'
	} else {
		''
	}
	_ = current
	return '<!doctype html>
<html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>${html_escape(title)} - idmesh console</title>
<style>
:root{
  color-scheme:light;
  --bg:#f7f7f5; --surface:#ffffff; --surface-subtle:#fbfbfa;
  --ink:#1b1c1e; --ink-muted:#676b73; --ink-faint:#8e939c;
  --line:#e6e7e4; --line-strong:#d5d7d2;
  --accent:#2f5d50; --accent-hover:#244a3f; --accent-soft:#e8f1ed;
  --danger:#a63737; --danger-soft:#fbeded; --warn:#96671f; --warn-soft:#faf2e2;
  --ok:#2d6a4f; --ok-soft:#e6f3ec;
  --radius:10px; --radius-sm:7px;
  --shadow:0 1px 2px rgba(20,24,20,.04), 0 6px 20px rgba(20,24,20,.03);
  --mono:ui-monospace,SFMono-Regular,"SF Mono",Menlo,Consolas,monospace;
  --sans:Inter,-apple-system,BlinkMacSystemFont,"Segoe UI",system-ui,sans-serif;
}
*{box-sizing:border-box}
html,body{margin:0;padding:0}
body{font:14px/1.55 var(--sans);background:var(--bg);color:var(--ink);-webkit-font-smoothing:antialiased}
a{color:var(--accent);text-decoration:none}
a:hover{text-decoration:underline}
.shell{display:grid;grid-template-columns:210px minmax(0,1fr);min-height:100vh}
.sidebar{background:var(--surface);border-right:1px solid var(--line);padding:24px 16px;display:flex;flex-direction:column;gap:28px;position:sticky;top:0;height:100vh}
.brand{display:flex;align-items:center;gap:11px;padding:0 8px}
.brand-mark{width:30px;height:30px;border-radius:8px;background:var(--accent);display:grid;place-items:center;color:#fff;font-weight:700;font-size:14px;letter-spacing:-.02em}
.brand-name{font-weight:650;font-size:15px;letter-spacing:-.01em}
.brand-sub{font-size:11px;color:var(--ink-faint);margin-top:-2px}
.nav{display:flex;flex-direction:column;gap:3px}
.nav-label{font-size:11px;font-weight:600;text-transform:uppercase;letter-spacing:.08em;color:var(--ink-faint);padding:0 10px 8px}
.nav-link{display:flex;align-items:center;gap:10px;padding:8px 10px;border-radius:var(--radius-sm);color:var(--ink-muted);font-weight:500;transition:background .12s,color .12s}
.nav-link:hover{background:var(--surface-subtle);color:var(--ink);text-decoration:none}
.nav-link.active{background:var(--accent-soft);color:var(--accent);font-weight:600}
.nav-icon{width:18px;display:inline-flex;align-items:center;justify-content:center;opacity:.85;flex:none}
.sidebar-foot{margin-top:auto;padding:12px 10px 0;border-top:1px solid var(--line);font-size:12px;color:var(--ink-faint)}
.sidebar-foot .mono{display:block;color:var(--ink-muted);font-size:11px;margin-top:4px}
.main{padding:28px 28px 64px;max-width:1220px;width:100%;min-width:0}
.page-head{display:flex;align-items:flex-end;justify-content:space-between;gap:20px;margin-bottom:24px}
.eyebrow{font-size:11px;font-weight:600;letter-spacing:.09em;text-transform:uppercase;color:var(--accent);margin-bottom:4px}
h1{font-size:26px;line-height:1.2;letter-spacing:-.025em;font-weight:650;margin:0}
h2{font-size:16px;letter-spacing:-.015em;font-weight:620;margin:0 0 14px}
h3{font-size:13px;font-weight:620;margin:0 0 6px}
.sub{color:var(--ink-muted);margin:6px 0 0;font-size:13px}
.card{background:var(--surface);border:1px solid var(--line);border-radius:var(--radius);box-shadow:var(--shadow);padding:22px;margin-bottom:20px}
.card-head{display:flex;align-items:center;justify-content:space-between;gap:12px;margin-bottom:16px}
.stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:14px;margin-bottom:22px}
.stat{background:var(--surface);border:1px solid var(--line);border-radius:var(--radius);padding:18px 20px;box-shadow:var(--shadow)}
.stat-label{font-size:12px;color:var(--ink-muted);display:flex;align-items:center;justify-content:space-between}
.stat-value{font-size:28px;font-weight:650;letter-spacing:-.03em;margin-top:6px;line-height:1.1}
.stat-link{font-size:12px;color:var(--ink-faint)}
.btn{display:inline-flex;align-items:center;justify-content:center;gap:6px;border:1px solid var(--line-strong);background:var(--surface);color:var(--ink);font:inherit;font-weight:550;font-size:13px;padding:7px 13px;border-radius:var(--radius-sm);cursor:pointer;transition:background .12s,border-color .12s}
.btn:hover{background:var(--surface-subtle);text-decoration:none}
.btn-primary{background:var(--accent);border-color:var(--accent);color:#fff}
.btn-primary:hover{background:var(--accent-hover);border-color:var(--accent-hover)}
.btn-danger{color:var(--danger);border-color:#e7caca;background:var(--surface)}
.btn-danger:hover{background:var(--danger-soft)}
.btn-sm{padding:4px 9px;font-size:12px}
.btn-row{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
.table-wrap{overflow-x:auto}
table{border-collapse:collapse;width:100%;font-size:13px}
th{font-size:11px;text-transform:uppercase;letter-spacing:.06em;font-weight:600;color:var(--ink-faint);text-align:left;padding:10px 12px;border-bottom:1px solid var(--line);white-space:nowrap}
td{padding:12px;border-bottom:1px solid var(--line);vertical-align:middle}
tbody tr:last-child td{border-bottom:0}
tbody tr:hover{background:var(--surface-subtle)}
.empty{padding:34px 16px;text-align:center;color:var(--ink-faint);font-size:13px}
.badge{display:inline-flex;align-items:center;gap:5px;padding:2px 8px;border-radius:999px;font-size:11px;font-weight:600;white-space:nowrap}
.badge::before{content:"";width:6px;height:6px;border-radius:50%;background:currentColor}
.badge-ok{background:var(--ok-soft);color:var(--ok)}
.badge-warn{background:var(--warn-soft);color:var(--warn)}
.badge-muted{background:#f0f0ee;color:var(--ink-muted)}
.badge-danger{background:var(--danger-soft);color:var(--danger)}
.mono{font-family:var(--mono);font-size:12px;overflow-wrap:anywhere}
td.actions-cell{white-space:nowrap}
th:nth-child(2),td:nth-child(2){white-space:nowrap}
.btn-sm{padding:4px 8px;font-size:12px}
.cell-strong{font-weight:600}
.user-cell{display:flex;align-items:center;gap:10px}
.avatar{width:30px;height:30px;border-radius:50%;object-fit:cover;border:1px solid var(--line);flex:none;background:var(--accent-soft)}
.avatar-fallback{display:grid;place-items:center;color:var(--accent);font-weight:650;font-size:12px;text-transform:uppercase}
textarea{font:13px/1.45 var(--mono);padding:8px 10px;border:1px solid var(--line-strong);border-radius:var(--radius-sm);background:var(--surface);color:var(--ink);width:100%;resize:vertical;outline:none}
textarea:focus{border-color:var(--accent);box-shadow:0 0 0 3px var(--accent-soft)}
.muted{color:var(--ink-muted)}
.form-grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:14px}
.field{display:flex;flex-direction:column;gap:5px}
.field label{font-size:12px;font-weight:600;color:var(--ink-muted)}
input,select{font:inherit;font-size:13px;padding:8px 10px;border:1px solid var(--line-strong);border-radius:var(--radius-sm);background:var(--surface);color:var(--ink);outline:none;transition:border-color .12s,box-shadow .12s}
input:focus,select:focus{border-color:var(--accent);box-shadow:0 0 0 3px var(--accent-soft)}
input::placeholder{color:var(--ink-faint)}
.form-footer{margin-top:16px;display:flex;align-items:center;gap:10px}
.flash{background:var(--accent-soft);border:1px solid #cde0d7;color:var(--accent);padding:12px 16px;border-radius:var(--radius-sm);margin-bottom:20px;font-size:13px}
.flash-error{background:var(--danger-soft);border-color:#e7caca;color:var(--danger)}
.flash code{font-family:var(--mono);font-size:12px;background:rgba(255,255,255,.7);padding:2px 6px;border-radius:4px;display:inline-block;word-break:break-all}
.error{color:var(--danger);white-space:pre-wrap}
.inline-form{display:inline}
.panel-split{display:grid;grid-template-columns:minmax(0,1fr) 340px;gap:20px;align-items:start}
.token-box{background:var(--surface-subtle);border:1px dashed var(--line-strong);border-radius:var(--radius-sm);padding:12px;font-family:var(--mono);font-size:12px;word-break:break-all;color:var(--ink)}
.actions{display:flex;gap:6px;justify-content:flex-end;flex-wrap:nowrap;align-items:center}
.btn-sm{white-space:nowrap}
.menu{position:relative}
.menu summary{list-style:none;cursor:pointer}
.menu summary::-webkit-details-marker{display:none}
.menu-body{position:absolute;right:0;top:calc(100% + 6px);z-index:20;background:var(--surface);border:1px solid var(--line-strong);border-radius:var(--radius-sm);box-shadow:0 8px 24px rgba(20,24,20,.12);padding:5px;min-width:210px;text-align:left}
.menu-item{display:block;width:100%;text-align:left;border:0;background:none;padding:7px 9px;border-radius:5px;font:inherit;font-size:12px;cursor:pointer;color:var(--ink)}
.menu-item:hover{background:var(--surface-subtle);color:var(--accent)}
@media(max-width:860px){
  .shell{grid-template-columns:1fr}
  .sidebar{position:static;height:auto;flex-direction:row;align-items:center;justify-content:space-between;padding:14px 18px}
  .nav{flex-direction:row;gap:4px}
  .nav-label,.sidebar-foot{display:none}
  .main{padding:20px 18px 48px}
  .panel-split{grid-template-columns:1fr}
}
</style></head><body>
<div class="shell">
<aside class="sidebar">
  <div class="brand"><div class="brand-mark">im</div><div><div class="brand-name">idmesh</div><div class="brand-sub">authority console</div></div></div>
  <nav class="nav" aria-label="Main">
    <div class="nav-label">Manage</div>
    ${nav_link('/', 'Dashboard', icon_dashboard, section)}
    ${nav_link('/users', 'Users', icon_users, section)}
    ${nav_link('/clients', 'Clients', icon_clients, section)}
    ${nav_link('/peers', 'Peers', icon_peers, section)}
  </nav>
  <div class="sidebar-foot">Connected authority<span class="mono">${html_escape(node_url)}</span></div>
</aside>
<main class="main">
  ${flash}
  ${body}
</main>
</div>
</body></html>'
}

fn flash_html(kind string, text string) string {
	if text == '' {
		return ''
	}
	cls := if kind == 'error' { 'flash flash-error' } else { 'flash' }
	return '<div class="${cls}" role="status">${text}</div>'
}

fn error_page(message string) string {
	return '<div class="card"><h2>Something went wrong</h2><p class="error">${html_escape(message)}</p><p><a class="btn" href="/">Back to dashboard</a></p></div>'
}

fn badge(value string) string {
	return if value == 'active' || value == 'yes' || value == 'approved' {
		'<span class="badge badge-ok">${html_escape(value)}</span>'
	} else if value == 'disabled' || value == 'revoked' {
		'<span class="badge badge-danger">${html_escape(value)}</span>'
	} else if value == 'pending' || value == 'limited' {
		'<span class="badge badge-warn">${html_escape(value)}</span>'
	} else {
		'<span class="badge badge-muted">${html_escape(value)}</span>'
	}
}

fn page_head(eyebrow string, title string, subtitle string, action string) string {
	return '<div class="page-head"><div><div class="eyebrow">${html_escape(eyebrow)}</div><h1>${html_escape(title)}</h1><p class="sub">${html_escape(subtitle)}</p></div>${action}</div>'
}

// page_dashboard renders counts and quick links.
pub fn page_dashboard(users string, clients string, peers string, node_url string) string {
	body := page_head('Overview', 'Dashboard', 'A live view of your identity authority.', '') + '
<div class="stats">
  <div class="stat"><div class="stat-label">Users <a class="stat-link" href="/users">Manage</a></div><div class="stat-value">${users}</div></div>
  <div class="stat"><div class="stat-label">Clients <a class="stat-link" href="/clients">Manage</a></div><div class="stat-value">${clients}</div></div>
  <div class="stat"><div class="stat-label">Peers <a class="stat-link" href="/peers">Manage</a></div><div class="stat-value">${peers}</div></div>
</div>
<div class="card">
  <div class="card-head"><h2>Authority</h2><span class="badge badge-ok">connected</span></div>
  <div class="field"><label>Admin endpoint</label><div class="token-box">${html_escape(node_url)}</div></div>
  <p class="sub">Create users and relying clients first, then establish explicit trust with peer authorities.</p>
</div>'
	return layout('Dashboard', body, '', node_url)
}

fn root_url() string {
	return env_or('IDMESH_AUTHORITY_ADMIN_URL', 'http://127.0.0.1:8080')
}

fn render_error(mut ctx Context, message string) veb.Result {
	return ctx.html(layout('Error', error_page(message), flash_html('error', html_escape(message)), root_url()))
}

// page_users renders the user table and creation form.
pub fn page_users(rows []UserRow, flash string, flash_kind string) string {
	mut table := '<table><thead><tr><th>User</th><th>FQID</th><th>Email</th><th>Status</th><th>MFA</th><th></th></tr></thead><tbody>'
	for row in rows {
		uid := html_escape(row.uid)
		avatar := row_avatar(row)
		initial := html_escape(row_name(row).substr(0, 1).to_upper())
		avatar_html := if avatar != '' {
			'<img class="avatar" src="${html_escape(avatar)}" alt="" onerror="this.replaceWith(Object.assign(document.createElement(\'span\'),{className:\'avatar avatar-fallback\',textContent:\'${initial}\'}))">'
		} else {
			'<span class="avatar avatar-fallback" aria-hidden="true">${initial}</span>'
		}
		mut name := row_name(row)
		if name == '' {
			name = row.username
		}
		table += '<tr>
<td class="cell-strong"><div class="user-cell">${avatar_html}<div>${html_escape(name)}<div class="muted mono">${html_escape(row.username)}</div></div></div></td>
<td class="mono">${html_escape(row.fqid)}</td>
<td>${html_escape(row.email)}</td>
<td>${badge(row.status)}</td>
<td>${if row.mfa_enabled { badge('yes') } else { badge('no') }}</td>
<td class="actions-cell"><div class="actions">
<a class="btn btn-sm" href="/users/${uid}/edit">Edit</a>
<details class="menu"><summary class="btn btn-sm">Password</summary><div class="menu-body">
<form method="post" action="/users/${uid}/password"><button class="menu-item" type="submit" name="mode" value="generate">Generate temporary password</button></form>
<form method="post" action="/users/${uid}/password"><button class="menu-item" type="submit" name="mode" value="reset_link">Email one-time reset link</button></form>
</div></details>
<form class="inline-form" method="post" action="/users/${uid}/delete" onsubmit="return confirm(\'Delete ${html_escape(row.username)}?\')"><button class="btn btn-sm btn-danger" type="submit">Delete</button></form>
</div></td></tr>'
	}
	if rows.len == 0 {
		table += '<tr><td colspan="6" class="empty">No users yet. Create the first one below.</td></tr>'
	}
	table += '</tbody></table>'
	head := page_head('Directory', 'Users', 'Local identities, credentials and MFA state.', '')
	create := '<div class="card"><div class="card-head"><h2>New user</h2></div>
<form method="post" action="/users">
<div class="form-grid">
<div class="field"><label for="u-username">Username</label><input id="u-username" name="username" placeholder="alice" required></div>
<div class="field"><label for="u-name">Name (additional)</label><input id="u-name" name="name" placeholder="Alice Smith"></div>
<div class="field"><label for="u-email">Email</label><input id="u-email" name="email" type="email" placeholder="alice@corp.local"></div>
<div class="field"><label for="u-password">Initial password</label><input id="u-password" name="password" type="password" placeholder="At least 8 characters" required></div>
<div class="field"><label for="u-avatar">Avatar URL (predefined)</label><input id="u-avatar" name="avatar" placeholder="https://..."></div>
</div>
<div class="field" style="margin-top:14px"><label for="u-additional">Additional data (JSON object)</label><textarea id="u-additional" name="additional_json" rows="3" placeholder="{\"department\":\"sales\",\"locale\":\"en\"}"></textarea></div>
<div class="form-footer"><button class="btn btn-primary" type="submit">Create user</button></div>
</form></div>'
	return layout('Users', head + flash_html(flash_kind, flash) + '<div class="card"><div class="card-head"><h2>All users</h2><span class="badge badge-muted">${rows.len}</span></div><div class="table-wrap">' + table + '</div></div>' + create, '', root_url())
}

// page_edit_user renders the edit form for one user, including additional data.
pub fn page_edit_user(row UserRow, flash string, flash_kind string) string {
	head := page_head('Directory / Users', 'Edit user', html_escape(row.fqid), '<a class="btn" href="/users">< All users</a>')
	avatar := row_avatar(row)
	initial := html_escape(row_name(row).substr(0, 1).to_upper())
	avatar_preview := if avatar != '' {
		'<img class="avatar" src="${html_escape(avatar)}" alt="Current avatar" onerror="this.replaceWith(Object.assign(document.createElement(\'span\'),{className:\'avatar avatar-fallback\',textContent:\'${initial}\'}))">'
	} else {
		'<span class="avatar avatar-fallback" aria-hidden="true">${initial}</span>'
	}
	form := '<div class="card"><div class="card-head"><h2>Profile</h2>${avatar_preview}</div>
<form method="post" action="/users/${html_escape(row.uid)}/edit">
<div class="form-grid">
<div class="field"><label for="e-name">Name (additional)</label><input id="e-name" name="name" value="${html_escape(row_name(row))}"></div>
<div class="field"><label for="e-email">Email</label><input id="e-email" name="email" type="email" value="${html_escape(row.email)}"></div>
<div class="field"><label for="e-avatar">Avatar URL (predefined)</label><input id="e-avatar" name="avatar" value="${html_escape(avatar)}" placeholder="https://..."></div>
<div class="field"><label for="e-status">Status</label><select id="e-status" name="status">
<option value="active"${if row.status == 'active' { ' selected' } else { '' }}>active</option>
<option value="disabled"${if row.status == 'disabled' { ' selected' } else { '' }}>disabled</option>
</select></div>
</div>
<div class="field" style="margin-top:14px"><label for="e-additional">Additional data (JSON object)</label><textarea id="e-additional" name="additional_json" rows="5">${html_escape(additional_json(row))}</textarea><span class="sub">Any JSON object keys are stored on the user and shared in /userinfo, admin responses and access-token claims. The name and avatar fields above take precedence.</span></div>
<div class="form-footer"><button class="btn btn-primary" type="submit">Save changes</button><a class="btn" href="/users">Cancel</a></div>
</form></div>
<div class="card"><div class="card-head"><h2>Password</h2></div>
<p class="sub">Generate a temporary password shown once, or send a one-time reset link to the user\'s email.</p>
<div class="btn-row">
<form method="post" action="/users/${html_escape(row.uid)}/password"><button class="btn" type="submit" name="mode" value="generate">Generate temporary password</button></form>
<form method="post" action="/users/${html_escape(row.uid)}/password"><button class="btn" type="submit" name="mode" value="reset_link">Email reset link</button></form>
</div></div>'
	return layout('Users - Edit', head + flash_html(flash_kind, flash) + form, '', root_url())
}

// page_clients renders the client table and creation form.
pub fn page_clients(rows []ClientRow, flash string, flash_kind string) string {
	mut table := '<table><thead><tr><th>Client</th><th>Client ID</th><th>Redirect URIs</th><th>Scopes</th><th>MFA</th><th></th></tr></thead><tbody>'
	for row in rows {
		id := html_escape(row.client_id)
		table += '<tr>
<td class="cell-strong">${html_escape(row.name)}</td>
<td class="mono">${id}</td>
<td class="mono">${html_escape(row.redirect_uris.join(' '))}</td>
<td>${html_escape(row.scopes.join(' '))}</td>
<td>${if row.require_mfa { badge('yes') } else { badge('no') }}</td>
<td class="actions-cell"><div class="actions">
<a class="btn btn-sm" href="/clients/${id}/edit">Edit</a>
<form class="inline-form" method="post" action="/clients/${id}/delete" onsubmit="return confirm(\'Delete ${id}?\')"><button class="btn btn-sm btn-danger" type="submit">Delete</button></form>
</div></td></tr>'
	}
	if rows.len == 0 {
		table += '<tr><td colspan="6" class="empty">No relying clients yet. Register one below.</td></tr>'
	}
	table += '</tbody></table>'
	head := page_head('Access', 'Clients', 'Relying systems permitted to request tokens.', '')
	create := '<div class="card"><div class="card-head"><h2>New client</h2></div>
<form method="post" action="/clients">
<div class="form-grid">
<div class="field"><label for="c-id">Client ID</label><input id="c-id" name="client_id" placeholder="shop" required></div>
<div class="field"><label for="c-name">Display name</label><input id="c-name" name="name" placeholder="Shop"></div>
<div class="field"><label for="c-uri">Redirect URI</label><input id="c-uri" name="redirect_uri" placeholder="http://shop.local/cb" required></div>
<div class="field"><label for="c-scopes">Scopes</label><input id="c-scopes" name="scopes" placeholder="openid profile email"></div>
</div>
<div class="form-footer"><label style="display:flex;align-items:center;gap:6px;font-size:13px"><input type="checkbox" name="require_mfa" value="true" style="width:auto"> Require MFA</label><button class="btn btn-primary" type="submit">Create client</button></div>
</form></div>'
	return layout('Clients', head + flash_html(flash_kind, flash) + '<div class="card"><div class="card-head"><h2>All clients</h2><span class="badge badge-muted">${rows.len}</span></div><div class="table-wrap">' + table + '</div></div>' + create, '', root_url())
}

// page_edit_client renders the edit form for one client.
pub fn page_edit_client(row ClientRow, flash string, flash_kind string) string {
	id := html_escape(row.client_id)
	head := page_head('Access / Clients', 'Edit client', id, '<a class="btn" href="/clients">< All clients</a>')
	form := '<div class="card"><form method="post" action="/clients/${id}/edit">
<div class="form-grid">
<div class="field"><label for="e-name">Display name</label><input id="e-name" name="name" value="${html_escape(row.name)}"></div>
<div class="field"><label for="e-uri">Redirect URIs (space separated)</label><input id="e-uri" name="redirect_uris" value="${html_escape(row.redirect_uris.join(' '))}" required></div>
<div class="field"><label for="e-scopes">Scopes (space separated)</label><input id="e-scopes" name="scopes" value="${html_escape(row.scopes.join(' '))}"></div>
</div>
<div class="form-footer"><label style="display:flex;align-items:center;gap:6px;font-size:13px"><input type="checkbox" name="require_mfa" value="true" style="width:auto"${if row.require_mfa { ' checked' } else { '' }}> Require MFA</label><button class="btn btn-primary" type="submit">Save changes</button><a class="btn" href="/clients">Cancel</a></div>
</form></div>'
	return layout('Clients - Edit', head + flash_html(flash_kind, flash) + form, '', root_url())
}

// page_peers renders the peer table, add form and issued token.
pub fn page_peers(rows []PeerRow, issued_token string, flash string, flash_kind string) string {
	mut table := '<table><thead><tr><th>Node</th><th>URL</th><th>Trust</th><th>Sync</th><th>Status</th><th>Outbound</th><th></th></tr></thead><tbody>'
	for row in rows {
		id := urllib.query_escape(row.node_id)
		table += '<tr>
<td class="cell-strong mono">${html_escape(row.node_id)}</td>
<td class="mono">${html_escape(row.url)}</td>
<td>${badge(row.trust)}</td>
<td>${badge(row.sync_mode)}</td>
<td>${badge(row.status)}</td>
<td>${if row.has_token { badge('sealed') } else { badge('none') }}</td>
<td class="actions-cell"><div class="actions">
<a class="btn btn-sm" href="/peers/${id}/edit">Edit</a>
<form class="inline-form" method="post" action="/peers/token"><input type="hidden" name="node_id" value="${html_escape(row.node_id)}"><button class="btn btn-sm" type="submit">New token</button></form>
<form class="inline-form" method="post" action="/peers/${id}/delete" onsubmit="return confirm(\'Remove peer ${html_escape(row.node_id)}?\')"><button class="btn btn-sm btn-danger" type="submit">Delete</button></form>
</div></td></tr>'
	}
	if rows.len == 0 {
		table += '<tr><td colspan="7" class="empty">No trusted peers yet. Add one below.</td></tr>'
	}
	table += '</tbody></table>'
	token_html := if issued_token == '' {
		''
	} else {
		'<div class="flash"><strong>Peer token (shown once)</strong><div class="token-box" style="margin-top:8px">${html_escape(issued_token)}</div></div>'
	}
	head := page_head('Federation', 'Peers', 'Explicit, pairwise trust with other authorities.', '')
	add := '<div class="card"><div class="card-head"><h2>Add peer</h2></div>
<form method="post" action="/peers">
<div class="form-grid">
<div class="field"><label for="p-node">Node ID</label><input id="p-node" name="node_id" placeholder="idm:s2.corp" required></div>
<div class="field"><label for="p-url">URL</label><input id="p-url" name="url" placeholder="http://10.20.30.41:8080" required></div>
<div class="field"><label for="p-trust">Trust</label><select id="p-trust" name="trust"><option value="full">full</option><option value="limited">limited</option></select></div>
<div class="field"><label for="p-sync">Sync mode</label><select id="p-sync" name="sync_mode"><option value="both">both</option><option value="pull">pull</option><option value="push">push</option></select></div>
<div class="field"><label for="p-out">Outbound peer token (optional, sealed at rest)</label><input id="p-out" name="outbound_token" placeholder="idmp_..."></div>
</div>
<div class="form-footer"><button class="btn btn-primary" type="submit">Add peer</button></div>
</form></div>'
	return layout('Peers', head + flash_html(flash_kind, flash) + token_html + '<div class="card"><div class="card-head"><h2>Trusted peers</h2><span class="badge badge-muted">${rows.len}</span></div><div class="table-wrap">' + table + '</div></div>' + add, '', root_url())
}

fn select_options(selected string, values []string) string {
	mut out := ''
	for v in values {
		out += '<option value="${v}"${if v == selected { ' selected' } else { '' }}>${v}</option>'
	}
	return out
}

// page_edit_peer renders the edit form for one peer.
pub fn page_edit_peer(row PeerRow, flash string, flash_kind string) string {
	id := html_escape(row.node_id)
	head := page_head('Federation / Peers', 'Edit peer', id, '<a class="btn" href="/peers">< All peers</a>')

	form := '<div class="card"><form method="post" action="/peers/${urllib.query_escape(row.node_id)}/edit">
<div class="form-grid">
<div class="field"><label for="e-url">URL</label><input id="e-url" name="url" value="${html_escape(row.url)}" required></div>
<div class="field"><label for="e-trust">Trust</label><select id="e-trust" name="trust">${select_options(row.trust, ['full', 'limited'])}</select></div>
<div class="field"><label for="e-sync">Sync mode</label><select id="e-sync" name="sync_mode">${select_options(row.sync_mode, ['both', 'pull', 'push'])}</select></div>
<div class="field"><label for="e-transport">Push transport</label><select id="e-transport" name="push_transport">${select_options(row.push_transport, ['ws', 'http', 'relay', 'none'])}</select></div>
<div class="field"><label for="e-status">Status</label><select id="e-status" name="status">${select_options(row.status, ['pending', 'active', 'disabled'])}</select></div>
</div>
<div class="form-footer"><button class="btn btn-primary" type="submit">Save changes</button><a class="btn" href="/peers">Cancel</a></div>
</form></div>'
	return layout('Peers - Edit', head + flash_html(flash_kind, flash) + form, '', root_url())
}
