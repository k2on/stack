router::routes!("src/app");

fn main() {
    #[cfg(not(target_arch = "wasm32"))]
    router_platform_web::write_spa(&Route::router(), "target/docs").unwrap();
    #[cfg(target_arch = "wasm32")]
    router_platform_web::start(Route::router());
}
