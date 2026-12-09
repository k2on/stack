use router::Router;
use std::{fs, io, path::Path};
use ui::{Render, View, render};
use ui_platform_web::primitives;

pub fn write(router: &Router, dir: impl AsRef<Path>) -> io::Result<()> {
    router.0.iter().try_for_each(|route| {
        let file = dir.as_ref().join(file(&route.path));
        fs::create_dir_all(file.parent().unwrap())?;
        fs::write(file, format!("<!DOCTYPE html>{}", render(&[&links(&route.path), &primitives], &route.view)))
    })
}

fn file(path: &str) -> String {
    format!("{}.html", match path.trim_start_matches('/') { "" => "index", p => p })
}

fn links(from: &str) -> impl Fn(&View, Render) -> Option<String> + '_ {
    move |view, render| (view.kind == "link").then(|| {
        let up = "../".repeat(file(from).matches('/').count());
        format!("<a href=\"{up}{}\">{}</a>", file(view.prop("to")), render(&view.children[0]))
    })
}
