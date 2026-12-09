// Rebuild when pages are added. Remove once proc_macro::tracked_path is stable:
// https://github.com/rust-lang/rust/issues/99515
fn main() { println!("cargo:rerun-if-changed=src/app"); }
