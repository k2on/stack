// Rebuild when pages are added. Remove once proc_macro::tracked_path is stable.
fn main() { println!("cargo:rerun-if-changed=src/app"); }
