use proc_macro::TokenStream;
use std::{env, fs, path::Path};

#[proc_macro]
pub fn routes(input: TokenStream) -> TokenStream {
    let dir = Path::new(&env::var("CARGO_MANIFEST_DIR").unwrap()).join(input.to_string().trim_matches('"'));
    let mut files: Vec<_> = fs::read_dir(&dir).unwrap().map(|e| e.unwrap().path()).filter(|p| p.extension().is_some_and(|e| e == "rs")).collect();
    files.sort();

    let (mut mods, mut variants, mut paths, mut views) = (String::new(), String::new(), String::new(), String::new());
    for file in &files {
        let name = file.file_stem().unwrap().to_str().unwrap();
        let variant = name[..1].to_uppercase() + &name[1..];
        let path = if name == "index" { "/".to_string() } else { format!("/{name}") };
        mods += &format!("#[path = {:?}] pub mod {name};\n", file);
        variants += &format!("{variant},\n");
        paths += &format!("Route::{variant} => {path:?},\n");
        views += &format!("Route::{variant} => app::{name}::page(),\n");
    }

    format!("
        mod app {{ {mods} }}

        #[derive(Clone, Copy, Debug, PartialEq, Eq)]
        pub enum Route {{ {variants} }}

        impl ::router::Path for Route {{
            fn path(self) -> &'static str {{ match self {{ {paths} }} }}
        }}

        impl Route {{
            pub const ALL: &[Route] = &[{all}];
            pub fn view(self) -> ::ui::View {{ match self {{ {views} }} }}
            pub fn router() -> ::router::Router {{
                ::router::router(Route::ALL.iter().map(|r| ::router::route(::router::Path::path(*r), r.view())).collect::<Vec<_>>())
            }}
        }}
    ", all = variants.lines().map(|v| format!("Route::{v}")).collect::<String>()).parse().unwrap()
}
