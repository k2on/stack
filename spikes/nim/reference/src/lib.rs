//! A small player app: events in, facts and a rendered view out.
use data::{Datom, Db, Source, Value};
use std::cell::RefCell;
use ui::{View, hstack, text, vstack};

const PLAYER: u64 = 0;

fn fact(e: u64, a: &str, v: Value) -> Datom { Datom { e, a: a.into(), v } }
fn int(db: &Db, e: u64, a: &str) -> i64 { match db.get(e, a) { Some(Value::Int(i)) => *i, _ => 0 } }
fn tracks(db: &Db) -> Vec<String> {
    db.0.iter().filter(|d| d.a == "track/title").filter_map(|d| match &d.v { Value::Str(s) => Some(s.clone()), _ => None }).collect()
}

pub fn update(db: &Db, event: &str) -> Db {
    let (name, arg) = event.split_once('\t').unwrap_or((event, ""));
    let n = tracks(db).len() as i64;
    match name {
        "add" => db.transact([fact(100 + n as u64, "track/title", Value::Str(arg.into()))]),
        "play" if n > 0 => db.transact([fact(PLAYER, "player/track", Value::Int(arg.parse::<i64>().unwrap_or(0).rem_euclid(n))), fact(PLAYER, "player/playing", Value::Bool(true)), fact(PLAYER, "player/ms", Value::Int(0))]),
        "pause" => db.transact([fact(PLAYER, "player/playing", Value::Bool(false))]),
        "next" if n > 0 => db.transact([fact(PLAYER, "player/track", Value::Int((int(db, PLAYER, "player/track") + 1) % n)), fact(PLAYER, "player/ms", Value::Int(0))]),
        "tick" if db.get(PLAYER, "player/playing") == Some(&Value::Bool(true)) =>
            db.transact([fact(PLAYER, "player/ms", Value::Int(int(db, PLAYER, "player/ms").saturating_add(arg.parse().unwrap_or(0))))]),
        _ => db.clone(),
    }
}

pub fn view(db: &Db) -> View {
    let list = tracks(db);
    let current = int(db, PLAYER, "player/track");
    let ms = int(db, PLAYER, "player/ms");
    let playing = db.get(PLAYER, "player/playing") == Some(&Value::Bool(true));
    let progress = (ms as f64 / 180_000.0 * 100.0).min(100.0);
    let status = match (list.get(current as usize), playing) {
        (Some(t), true) => format!("Playing {t}"),
        (Some(t), false) => format!("Paused {t}"),
        (None, _) => "Nothing queued".into(),
    };
    let rows = list.iter().enumerate().map(|(i, t)| hstack([text(if i as i64 == current { "▶ " } else { "  " }), text(t.as_str())]));
    vstack([text(status), text(format!("{}:{:02} · {progress:.1}%", ms / 60_000, ms / 1000 % 60)), text(format!("{} tracks", list.len()))].into_iter().chain(rows).collect::<Vec<_>>())
}

thread_local! {
    static SOURCE: RefCell<Source> = RefCell::new(Source { id: 1, db: Db::default() });
    static OUT: RefCell<Vec<u8>> = RefCell::default();
}

/// One event in; the patch it produced and the new view out.
pub fn step_str(event: &str) -> String {
    let (next, message) = SOURCE.with(|s| s.borrow().update(|db| update(db, event)));
    let html = ui_platform_web::html(&view(&next.db));
    SOURCE.with(|s| s.replace(next));
    format!("{}{html}", data::encode(&message))
}

#[unsafe(no_mangle)]
pub extern "C" fn alloc(len: usize) -> *mut u8 { Vec::<u8>::with_capacity(len).leak().as_mut_ptr() }

/// Takes ownership of the input buffer; returns the output as `ptr << 32 | len`.
#[unsafe(no_mangle)]
pub unsafe extern "C" fn step(ptr: *mut u8, len: usize) -> u64 {
    let input = unsafe { String::from_raw_parts(ptr, len, len) };
    let out = step_str(&input).into_bytes();
    OUT.with(|o| { o.replace(out); let o = o.borrow(); ((o.as_ptr() as u64) << 32) | o.len() as u64 })
}
