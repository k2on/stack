use crate::{file, html};
use router::Router;
use std::cell::RefCell;
use wasm_bindgen::{JsCast, JsValue, closure::Closure};
use web_sys::{CustomEvent, HtmlAnchorElement, MouseEvent, window};

thread_local! {
    static SOURCE: RefCell<data::Source> = RefCell::new(data::Source { id: (js_sys::Math::random() * 9007199254740992.0) as u64, db: data::Db::default() });
}

pub fn start(router: Router) {
    let router: &'static Router = Box::leak(Box::new(router));
    let location = window().unwrap().location();
    if let Some(path) = route_path(router, &location.pathname().unwrap()) {
        update(|db| router::navigate(db, &path));
    }

    let on_message = Closure::<dyn Fn(CustomEvent)>::new(|e: CustomEvent| {
        let reply = e.detail().as_string().and_then(|s| data::decode(&s)).and_then(|m| SOURCE.with(|s| s.borrow().answer(&m)));
        if let Some(reply) = reply { send(&reply); }
    });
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
    window().unwrap().add_event_listener_with_callback("stack:in", on_message.as_ref().unchecked_ref()).unwrap();
    on_message.forget();
    on_click.forget();
    on_popstate.forget();
}

fn go(router: &Router, path: &str) {
    let db = update(|db| router::navigate(db, path));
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

/// Updates the shared log and sends the change.
fn update(f: impl FnOnce(&data::Db) -> data::Db) -> data::Db {
    let (next, message) = SOURCE.with(|s| s.borrow().update(f));
    SOURCE.with(|s| s.replace(next.clone()));
    send(&message);
    next.db
}

/// Hands a message to whoever listens on the page, e.g. the devtools extension.
fn send(message: &data::Message) {
    let init = web_sys::CustomEventInit::new();
    init.set_detail(&data::encode(message).into());
    let event = CustomEvent::new_with_event_init_dict("stack:out", &init).unwrap();
    window().unwrap().dispatch_event(&event).unwrap();
}
