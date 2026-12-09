use router::Router;
use std::{fs, io, path::Path};
use ui_platform_web::html;

pub fn write(router: &Router, dir: impl AsRef<Path>) -> io::Result<()> {
    for route in &router.0 {
        let name = match route.path.trim_start_matches('/') { "" => "index", p => p };
        let file = dir.as_ref().join(format!("{name}.html"));
        fs::create_dir_all(file.parent().unwrap())?;
        fs::write(file, format!("<!DOCTYPE html>{}", html(&route.view)))?;
    }
    Ok(())
}
