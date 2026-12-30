// Thin client for the authority Admin API.
module main

import net.http
import time

// Response is a transport-neutral HTTP response.
pub struct Response {
pub:
	status int
	body   string
}

// AdminTransport is the seam used by tests.
pub interface AdminTransport {
	get(url string, headers map[string]string) !Response
	post(url string, headers map[string]string, body string) !Response
	patch(url string, headers map[string]string, body string) !Response
	delete(url string, headers map[string]string) !Response
}

// NetAdminTransport talks to the network with net.http.
pub struct NetAdminTransport {
pub:
	timeout_seconds int = 15
}

// get performs a GET request.
pub fn (t NetAdminTransport) get(url string, headers map[string]string) !Response {
	header := http.new_custom_header_from_map(headers)!
	resp := http.fetch(http.FetchConfig{
		url:          url
		method:       .get
		header:       header
		read_timeout: t.timeout_seconds * time.second
	})!
	return Response{ status: resp.status_code, body: resp.body }
}

// post performs a POST request.
pub fn (t NetAdminTransport) post(url string, headers map[string]string, body string) !Response {
	header := http.new_custom_header_from_map(headers)!
	resp := http.fetch(http.FetchConfig{
		url:          url
		method:       .post
		header:       header
		data:         body
		read_timeout: t.timeout_seconds * time.second
	})!
	return Response{ status: resp.status_code, body: resp.body }
}

// patch performs a PATCH request.
pub fn (t NetAdminTransport) patch(url string, headers map[string]string, body string) !Response {
	header := http.new_custom_header_from_map(headers)!
	resp := http.fetch(http.FetchConfig{
		url:          url
		method:       .patch
		header:       header
		data:         body
		read_timeout: t.timeout_seconds * time.second
	})!
	return Response{ status: resp.status_code, body: resp.body }
}

// delete performs a DELETE request.
pub fn (t NetAdminTransport) delete(url string, headers map[string]string) !Response {
	header := http.new_custom_header_from_map(headers)!
	resp := http.fetch(http.FetchConfig{
		url:          url
		method:       .delete
		header:       header
		read_timeout: t.timeout_seconds * time.second
	})!
	return Response{ status: resp.status_code, body: resp.body }
}

// AuthorityClient calls the Admin API with the bootstrap token.
pub struct AuthorityClient {
pub:
	base_url    string
	admin_token string
	transport   AdminTransport
}

// new_authority_client builds a client with the network transport.
pub fn new_authority_client(base_url string, admin_token string) AuthorityClient {
	return AuthorityClient{
		base_url:    base_url.trim_right('/')
		admin_token: admin_token
		transport:   NetAdminTransport{}
	}
}

// with_transport returns a copy using another transport (tests).
pub fn (c AuthorityClient) with_transport(transport AdminTransport) AuthorityClient {
	return AuthorityClient{
		base_url:    c.base_url
		admin_token: c.admin_token
		transport:   transport
	}
}

fn (c &AuthorityClient) headers() map[string]string {
	return {
		'X-Admin-Token': c.admin_token
		'Accept':        'application/json'
	}
}

// get calls an admin endpoint.
pub fn (c &AuthorityClient) get(path string) !string {
	resp := c.transport.get('${c.base_url}${path}', c.headers())!
	if resp.status < 200 || resp.status >= 300 {
		return error('authority returned HTTP ${resp.status}: ${resp.body}')
	}
	return resp.body
}

// post calls an admin endpoint with a JSON body.
pub fn (c &AuthorityClient) post(path string, body string) !string {
	mut headers := c.headers()
	headers['Content-Type'] = 'application/json'
	resp := c.transport.post('${c.base_url}${path}', headers, body)!
	if resp.status < 200 || resp.status >= 300 {
		return error('authority returned HTTP ${resp.status}: ${resp.body}')
	}
	return resp.body
}

// patch calls an admin endpoint with a JSON body.
pub fn (c &AuthorityClient) patch(path string, body string) !string {
	mut headers := c.headers()
	headers['Content-Type'] = 'application/json'
	resp := c.transport.patch('${c.base_url}${path}', headers, body)!
	if resp.status < 200 || resp.status >= 300 {
		return error('authority returned HTTP ${resp.status}: ${resp.body}')
	}
	return resp.body
}

// delete calls an admin endpoint.
pub fn (c &AuthorityClient) delete(path string) !string {
	resp := c.transport.delete('${c.base_url}${path}', c.headers())!
	if resp.status < 200 || resp.status >= 300 {
		return error('authority returned HTTP ${resp.status}: ${resp.body}')
	}
	return resp.body
}
