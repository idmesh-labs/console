module main

struct MockTransport {
	responses map[string]Response
}

fn (m MockTransport) get(url string, _headers map[string]string) !Response {
	return m.responses['GET ${url}'] or { error('mock: no response for GET ${url}') }
}

fn (m MockTransport) post(url string, _headers map[string]string, _body string) !Response {
	return m.responses['POST ${url}'] or { error('mock: no response for POST ${url}') }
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
	input := "<a href=\"x\">&'"
	assert html_escape(input) == '&lt;a href=&quot;x&quot;&gt;&amp;&#39;'
	assert html_escape('plain') == 'plain'
}
