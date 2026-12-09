use crate::{file, html};
use router::Router;
use std::cell::RefCell;
use wasm_bindgen::{JsCast, JsValue, closure::Closure};
use web_sys::{HtmlAnchorElement, MouseEvent, window};

thread_local! {
    static DB: RefCell<data::Db> = RefCell::default();
    static ID: u64 = (js_sys::Math::random() * 9007199254740992.0) as u64;
}

pub fn start(router: Router) {
    let router: &'static Router = Box::leak(Box::new(router));
    let location = window().unwrap().location();
    if let Some(path) = route_path(router, &location.pathname().unwrap()) {
        DB.with(|db| db.replace_with(|db| router::navigate(db, &path)));
    }
    publish(0);

    let on_click = Closure::<dyn Fn(MouseEvent)>::new(move |e: MouseEvent| {
        if e.default_prevented() || e.button() != 0 || e.meta_key() || e.ctrl_key() || e.shift_key() || e.alt_key() { return; }
        let Some(a) = e.target()
            .and_then(|t| t.dyn_into::<web_sys::Element>().ok())
            .and_then(|el| el.closest("a").ok().flatten())
            .and_then(|a| a.dyn_into::<HtmlAnchorElement>().ok()) else { return };
        if !a.target().is_empty() || a.origin() != window().unwrap().location().origin().unwrap() { return; }
        if let Some(path) = route_path(router, &a.pathname()) {
            e.prevent_default();
            window().unwrap().history().unwrap().push_state_with_url(&JsValue::NULL, "", Some(&a.href())).unwrap();
            go(router, &path);
        }
    });

    let on_popstate = Closure::<dyn Fn()>::new(move || {
        if let Some(path) = route_path(router, &window().unwrap().location().pathname().unwrap()) {
            go(router, &path);
        }
    });

    let doc = window().unwrap().document().unwrap();
    doc.add_event_listener_with_callback("click", on_click.as_ref().unchecked_ref()).unwrap();
    window().unwrap().add_event_listener_with_callback("popstate", on_popstate.as_ref().unchecked_ref()).unwrap();
    on_click.forget();
    on_popstate.forget();
}

fn go(router: &Router, path: &str) {
    let from = DB.with(|db| db.borrow().0.len());
    let db = DB.with(|db| {
        db.replace_with(|db| router::navigate(db, path));
        db.borrow().clone()
    });
    publish(from);
    let current = router::current(&db);
    if let Some(route) = router.0.iter().find(|r| r.path == current) {
        let doc = window().unwrap().document().unwrap();
        doc.query_selector("main").unwrap().unwrap().set_inner_html(&html(route));
        window().unwrap().scroll_to_with_x_and_y(0.0, 0.0);
    }
}

fn route_path(router: &Router, pathname: &str) -> Option<String> {
    let name = match pathname.rsplit('/').next() { Some("") | None => "index.html", Some(n) => n };
    router.0.iter().find(|r| file(&r.path) == name).map(|r| r.path.clone())
}

/// Exposes the whole log for readers that join late, and sends what changed
/// since `from` to those already listening.
fn publish(from: usize) {
    let (all, new) = DB.with(|db| {
        let (db, id) = (db.borrow(), ID.with(|id| *id));
        (data::encode(&db.patch(id, 0)), data::encode(&db.patch(id, from)))
    });
    js_sys::Reflect::set(&window().unwrap(), &"__STACK_DB__".into(), &all.into()).unwrap();
    let init = web_sys::CustomEventInit::new();
    init.set_detail(&new.into());
    let event = web_sys::CustomEvent::new_with_event_init_dict("stack:db", &init).unwrap();
    window().unwrap().dispatch_event(&event).unwrap();
}
