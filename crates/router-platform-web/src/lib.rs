#[cfg(target_arch = "wasm32")]
mod spa;
#[cfg(target_arch = "wasm32")]
pub use spa::start;

use router::{Route, Router};
use std::{fs, io, path::Path};
use ui::{Render, View, render};
use ui_platform_web::primitives;

pub fn write(router: &Router, dir: impl AsRef<Path>) -> io::Result<()> {
    write_with(router, dir, |_, body| format!("<!DOCTYPE html>{body}"))
}

pub fn write_spa(router: &Router, dir: impl AsRef<Path>) -> io::Result<()> {
    write_with(router, dir, |route, body| {
        format!("<!DOCTYPE html><main>{body}</main><script type=\"module\">import init from \"./{}app.js\"; init();</script>", up(&route.path))
    })
}

fn write_with(router: &Router, dir: impl AsRef<Path>, page: impl Fn(&Route, String) -> String) -> io::Result<()> {
    router.0.iter().try_for_each(|route| {
        let file = dir.as_ref().join(file(&route.path));
        fs::create_dir_all(file.parent().unwrap())?;
        fs::write(file, page(route, html(route)))
    })
}

fn html(route: &Route) -> String {
    render(&[&links(&route.path), &primitives], &route.view)
}

fn file(path: &str) -> String {
    format!("{}.html", match path.trim_start_matches('/') { "" => "index", p => p })
}

fn up(from: &str) -> String {
    "../".repeat(file(from).matches('/').count())
}

fn links(from: &str) -> impl Fn(&View, Render) -> Option<String> + '_ {
    move |view, render| (view.kind == "link").then(|| {
        format!("<a href=\"{}{}\">{}</a>", up(from), file(view.prop("to")), view.children.iter().map(render).collect::<String>())
    })
}
