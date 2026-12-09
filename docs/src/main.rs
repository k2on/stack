mod app {
    pub mod hstack;
    pub mod index;
    pub mod text;
    pub mod vstack;
}

use router::{route, router};

fn main() {
    let site = router([
        route("/", app::index::page()),
        route("/text", app::text::page()),
        route("/vstack", app::vstack::page()),
        route("/hstack", app::hstack::page()),
    ]);
    router_platform_web::write(&site, "target/docs").unwrap();
}
