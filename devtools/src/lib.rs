// Build into the extension:
//   cargo build -p devtools --release --target wasm32-unknown-unknown
//   wasm-bindgen --target web --no-typescript --out-dir devtools/extension --out-name app target/wasm32-unknown-unknown/release/devtools.wasm

use data::{Db, Replica, Value};
use std::cell::RefCell;
use ui::{View, hstack, text, vstack};
use wasm_bindgen::prelude::wasm_bindgen;

thread_local! {
    static REPLICA: RefCell<Replica> = RefCell::default();
}

/// Applies a message from the app and returns the panel's HTML.
#[wasm_bindgen]
pub fn receive(message: &str) -> String {
    if let Some(m) = data::decode(message) { REPLICA.with(|r| r.replace_with(|r| r.receive(&m))); }
    html()
}

/// The message that asks the app for its whole log.
#[wasm_bindgen]
pub fn pull() -> String {
    data::encode(&data::Message::Pull)
}

/// Forgets the log, e.g. when the inspected page navigates away.
#[wasm_bindgen]
pub fn reset() -> String {
    REPLICA.with(|r| r.take());
    html()
}

fn html() -> String {
    REPLICA.with(|r| ui_platform_web::html(&view(&r.borrow().db)))
}

fn view(db: &Db) -> View {
    let rows = db.0.iter().enumerate().map(|(i, d)| {
        hstack([text(format!("#{i}")), text(" · "), text(d.e.to_string()), text(" · "), text(d.a.clone()), text(" · "), text(value(&d.v))])
    });
    vstack([text(format!("{} facts", db.0.len()))].into_iter().chain(rows).collect::<Vec<_>>())
}

fn value(v: &Value) -> String {
    match v { Value::Str(s) => s.clone(), Value::Int(i) => i.to_string(), Value::Bool(b) => b.to_string() }
}
