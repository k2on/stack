pub use router_macros::routes;

use ui::View;

pub struct Route {
    pub path: String,
    pub view: View,
}

pub struct Router(pub Vec<Route>);

pub struct Link {
    pub to: String,
    pub child: View,
}

pub fn route(path: impl Into<String>, view: View) -> Route { Route { path: path.into(), view } }
pub fn router(routes: impl Into<Vec<Route>>) -> Router { Router(routes.into()) }
pub fn link(to: impl Into<String>, child: View) -> View { View::Custom(Box::new(Link { to: to.into(), child })) }
