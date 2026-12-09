pub use router_macros::routes;

use ui::View;

pub struct Route {
    pub path: String,
    pub view: View,
}

pub struct Router(pub Vec<Route>);

pub fn route(path: impl Into<String>, view: View) -> Route { Route { path: path.into(), view } }
pub fn router(routes: impl Into<Vec<Route>>) -> Router { Router(routes.into()) }
