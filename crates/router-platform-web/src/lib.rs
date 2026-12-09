use router::{Link, Router};
use std::{any::Any, fs, io, path::Path};
use ui::View;
use ui_platform_web::html_with;

pub fn write(router: &Router, dir: impl AsRef<Path>) -> io::Result<()> {
    for route in &router.0 {
        let file = dir.as_ref().join(file(&route.path));
        fs::create_dir_all(file.parent().unwrap())?;
        fs::write(file, format!("<!DOCTYPE html>{}", render(&route.view, &route.path)))?;
    }
    Ok(())
}

fn file(path: &str) -> String {
    format!("{}.html", match path.trim_start_matches('/') { "" => "index", p => p })
}

fn render(view: &View, from: &str) -> String {
    html_with(view, &|x| link(x, from))
}

fn link(x: &dyn Any, from: &str) -> String {
    let link = x.downcast_ref::<Link>().expect("router-platform-web only renders router links");
    let up = "../".repeat(file(from).matches('/').count());
    format!("<a href=\"{up}{}\">{}</a>", file(&link.to), render(&link.child, from))
}
