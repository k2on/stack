// Build into the extension:
//   cargo build -p devtools --release --target wasm32-unknown-unknown
//   wasm-bindgen --target web --no-typescript --out-dir devtools/extension --out-name app target/wasm32-unknown-unknown/release/devtools.wasm

use data::{Db, Value};
use ui::{View, hstack, text, vstack};
use wasm_bindgen::prelude::wasm_bindgen;

#[wasm_bindgen]
pub fn render(log: &str) -> String {
    ui_platform_web::html(&view(&data::decode(log)))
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
