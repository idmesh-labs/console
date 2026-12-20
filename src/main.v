module main

import veb

pub struct App {}

pub struct Context {
	veb.Context
}

@['/'; get]
pub fn (app &App) index(mut ctx Context) veb.Result {
	return ctx.text('idmesh console (phase 1 skeleton)')
}

@['/healthz'; get]
pub fn (app &App) healthz(mut ctx Context) veb.Result {
	return ctx.json('{"status":"ok"}')
}

fn main() {
	mut app := &App{}
	println('idmesh-console listening on http://127.0.0.1:8081')
	veb.run[App, Context](mut app, 8081)
}
