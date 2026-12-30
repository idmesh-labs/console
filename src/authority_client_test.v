module main

import json2

struct MockTransport {
	responses map[string]Response
}

fn (m MockTransport) get(url string, _headers map[string]string) !Response {
	return m.responses['GET ${url}'] or { error('mock: no response for GET ${url}') }
}

fn (m MockTransport) post(url string, _headers map[string]string, _body string) !Response {
	return m.responses['POST ${url}'] or { error('mock: no response for POST ${url}') }
}

fn (m MockTransport) patch(url string, _headers map[string]string, _body string) !Response {
	return m.responses['PATCH ${url}'] or { error('mock: no response for PATCH ${url}') }
}

fn (m MockTransport) delete(url string, _headers map[string]string) !Response {
	return m.responses['DELETE ${url}'] or { error('mock: no response for DELETE ${url}') }
}

fn test_client_get() ! {
	client := new_authority_client('http://auth.local/', 'tok').with_transport(MockTransport{
		responses: {
			'GET http://auth.local/admin/v1/users': Response{
				status: 200
				body:   '[]'
			}
		}
	})
	body := client.get('/admin/v1/users')!
	assert body == '[]'
}

fn test_client_post() ! {
	client := new_authority_client('http://auth.local', 'tok').with_transport(MockTransport{
		responses: {
			'POST http://auth.local/admin/v1/users': Response{
				status: 201
				body:   '{"uid":"u1"}'
			}
		}
	})
	body := client.post('/admin/v1/users', '{"username":"a"}')!
	assert body.contains('u1')
}

fn test_client_patch_and_delete() ! {
	client := new_authority_client('http://auth.local', 'tok').with_transport(MockTransport{
		responses: {
			'PATCH http://auth.local/admin/v1/users/u1':  Response{
				status: 200
				body:   '{"uid":"u1","display_name":"B"}'
			}
			'DELETE http://auth.local/admin/v1/users/u1': Response{
				status: 200
				body:   '{"status":"ok"}'
			}
		}
	})
	assert client.patch('/admin/v1/users/u1', '{}')!.contains('"B"')
	assert client.delete('/admin/v1/users/u1')!.contains('ok')
}

fn test_client_error_status() ! {
	client := new_authority_client('http://auth.local', 'tok').with_transport(MockTransport{
		responses: {
			'GET http://auth.local/admin/v1/users': Response{
				status: 401
				body:   'unauthorized'
			}
		}
	})
	client.get('/admin/v1/users') or {
		assert err.msg().contains('401')
		return
	}
	assert false
}

fn test_html_escape() {
	input := '<a href="x">&\''
	assert html_escape(input) == '&lt;a href=&quot;x&quot;&gt;&amp;&#39;'
	assert html_escape('plain') == 'plain'
}

fn test_page_rendering_and_escaping() {
	users := page_users([UserRow{
		uid:         'u1'
		fqid:        'alice@idm:s1.corp'
		username:    'alice'
		email:       'a@b.c'
		status:      'active'
		mfa_enabled: true
		additional:  {
			'name':   json2.Any('<script>')
			'avatar': json2.Any('https://img.local/a.png')
		}
	}], '', '')
	assert users.contains('&lt;script&gt;')
	assert !users.contains('<script>')
	assert users.contains('https://img.local/a.png')
	assert users.contains('/users/u1/edit')
	assert users.contains('Generate temporary password')
	assert users.contains('Email one-time reset link')
	assert users.contains('nav-link active')

	edit := page_edit_user(UserRow{
		uid:        'u1'
		fqid:       'alice@idm:s1.corp'
		username:   'alice'
		email:      'a@b.c'
		status:     'active'
		additional: {
			'name':       json2.Any('Alice')
			'avatar':     json2.Any('')
			'department': json2.Any('sales')
		}
	}, '', '')
	assert edit.contains('Additional data (JSON object)')
	assert edit.contains('Avatar URL (predefined)')
	assert edit.contains('&quot;department&quot;')

	clients := page_clients([ClientRow{
		client_id: 'shop'
		name:      'Shop'
	}], '', '')
	assert clients.contains('/clients/shop/edit')
	assert clients.contains('/clients/shop/delete')

	peers := page_peers([PeerRow{
		node_id:   'idm:s2.corp'
		url:       'http://peer.local'
		trust:     'full'
		sync_mode: 'both'
		status:    'pending'
		has_token: true
	}], '', '', '')
	assert peers.contains('sealed')
	assert peers.contains('/peers/idm%3As2.corp/edit')
}
