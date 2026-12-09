pub use router_macros::routes;

use ui::View;

pub struct Route {
    pub path: String,
    pub view: View,
}

pub struct Router(pub Vec<Route>);

pub fn route(path: impl Into<String>, view: View) -> Route { Route { path: path.into(), view } }
pub fn router(routes: impl Into<Vec<Route>>) -> Router { Router(routes.into()) }
pub fn link(to: impl Into<String>, child: View) -> View { View { kind: "link", props: vec![("to", to.into())], children: vec![child] } }

const NAV: data::Entity = 0;

pub fn navigate(db: &data::Db, path: &str) -> data::Db {
    db.transact([data::Datom { e: NAV, a: "router/path".into(), v: data::Value::Str(path.into()) }])
}

pub fn current(db: &data::Db) -> &str {
    match db.get(NAV, "router/path") { Some(data::Value::Str(p)) => p, _ => "/" }
}
