router::routes!("src/app");

fn main() {
    router_platform_web::write(&Route::router(), "target/docs").unwrap();
}
