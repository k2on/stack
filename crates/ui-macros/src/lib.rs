//! `#[view]` splits a view function into a fixed `TEMPLATE` and a `slots`
//! function that computes only what changes, so platforms can build the
//! shape ahead of time. The body may contain primitives, other `#[view]`
//! functions, string literals, any expression as a prop, and `if`/`else`.

use proc_macro::TokenStream;
use proc_macro2::TokenStream as Tokens;
use quote::quote;
use syn::{Block, Error, Expr, FnArg, ItemFn, Lit, Pat, Result, Stmt, spanned::Spanned};

#[proc_macro_attribute]
pub fn view(_: TokenStream, item: TokenStream) -> TokenStream {
    expand(syn::parse_macro_input!(item as ItemFn)).unwrap_or_else(Error::into_compile_error).into()
}

fn expand(f: ItemFn) -> Result<Tokens> {
    let (vis, sig, block, name) = (&f.vis, &f.sig, &f.block, &f.sig.ident);
    let (template, slots) = node(single(block)?, 0)?;
    let args = sig.inputs.iter().map(|arg| match arg {
        FnArg::Typed(t) => match &*t.pat { Pat::Ident(p) => Ok(&p.ident), p => Err(Error::new(p.span(), "use a plain name")) },
        a => Err(Error::new(a.span(), "#[view] can't take self")),
    }).collect::<Result<Vec<_>>>()?;
    let (generics, inputs) = (&sig.generics, &sig.inputs);
    Ok(quote! {
        #vis #sig { ::ui::instantiate(&#name::TEMPLATE, &#name::slots(#(#args),*)) }

        #[doc(hidden)]
        #vis mod #name {
            #[allow(unused_imports)]
            use super::*;
            pub const TEMPLATE: ::ui::Template = #template;
            #[allow(unused_variables)]
            pub fn slots #generics(#inputs) -> ::std::vec::Vec<::ui::Slot> { ::std::vec![#(#slots),*] }
            /// Checks the body as ordinary Rust.
            #[allow(dead_code)]
            fn check #generics(#inputs) -> ::ui::View #block
        }
    })
}

/// A view: returns its template, and the slots it uses numbered from `first`.
fn node(e: &Expr, first: usize) -> Result<(Tokens, Vec<Tokens>)> {
    match e {
        Expr::Paren(p) => node(&p.expr, first),
        Expr::Block(b) => node(single(&b.block)?, first),
        Expr::If(i) => {
            let arms = branches(i)?;
            let built = arms.iter().map(|(_, body)| node(body, 0)).collect::<Result<Vec<_>>>()?;
            let templates = built.iter().map(|(t, _)| t);
            let picks = arms.iter().zip(&built).enumerate().map(|(n, ((cond, _), (_, slots)))| {
                let pick = quote!({ ::ui::Slot::Branch(#n, ::std::vec![#(#slots),*]) });
                match cond { Some(c) => quote!(if #c #pick else), None => pick }
            });
            Ok((quote!(::ui::Template::If { slot: #first, branches: &[#(#templates),*] }), vec![quote!(#(#picks)*)]))
        }
        Expr::Call(call) => {
            let Expr::Path(path) = &*call.func else { return Err(unsupported(e)) };
            let name = path.path.segments.last().unwrap().ident.to_string();
            let args: Vec<&Expr> = call.args.iter().collect();
            match primitive(&name) {
                Some(layout) if layout.len() == args.len() => primitive_node(&name, layout, &args, first),
                Some(layout) => Err(Error::new(call.span(), format!("`{name}` takes {} argument(s)", layout.len()))),
                None => {
                    let path = &path.path;
                    Ok((quote!(::ui::Template::Component { slot: #first, template: &#path::TEMPLATE }),
                        vec![quote!(::ui::Slot::Component(#path::slots(#(#args),*)))]))
                }
            }
        }
        _ => Err(unsupported(e)),
    }
}

enum Arg { Prop(&'static str), Child, Children }

/// The primitives `#[view]` knows, and what each argument is.
fn primitive(name: &str) -> Option<&'static [Arg]> {
    match name {
        "text" => Some(&[Arg::Prop("value")]),
        "vstack" | "hstack" => Some(&[Arg::Children]),
        "link" => Some(&[Arg::Prop("to"), Arg::Child]),
        _ => None,
    }
}

/// Turns a prop expression into the text the view stores.
fn convert(kind: &str, e: &Expr) -> Tokens {
    match kind {
        "link" => quote!(::std::string::String::from(::router::Path::path(#e))),
        _ => quote!(::std::convert::Into::<::std::string::String>::into(#e)),
    }
}

fn primitive_node(kind: &str, layout: &[Arg], args: &[&Expr], first: usize) -> Result<(Tokens, Vec<Tokens>)> {
    let (props, children, slots) = layout.iter().zip(args).try_fold((vec![], vec![], vec![]), |(props, children, slots), (arg, e)| {
        let next = first + slots.len();
        Ok::<_, Error>(match (arg, e) {
            (Arg::Prop(p), Expr::Lit(l)) if matches!(l.lit, Lit::Str(_)) => ([props, vec![quote!((#p, ::ui::Prop::Text(#l)))]].concat(), children, slots),
            (Arg::Prop(p), e) => {
                let value = convert(kind, e);
                ([props, vec![quote!((#p, ::ui::Prop::Slot(#next)))]].concat(), children, [slots, vec![quote!(::ui::Slot::Text(#value))]].concat())
            }
            (Arg::Child, e) => { let (t, s) = node(e, next)?; (props, [children, vec![t]].concat(), [slots, s].concat()) }
            (Arg::Children, Expr::Array(a)) => a.elems.iter().try_fold((props, children, slots), |(props, children, slots), e| {
                let (t, s) = node(e, first + slots.len())?;
                Ok::<_, Error>((props, [children, vec![t]].concat(), [slots, s].concat()))
            })?,
            (Arg::Children, e) => return Err(Error::new(e.span(), "children must be an array: [a, b, ...]")),
        })
    })?;
    Ok((quote!(::ui::Template::Node { kind: #kind, props: &[#(#props),*], children: &[#(#children),*] }), slots))
}

/// The conditions and bodies of an `if`/`else if`/`else` chain.
fn branches(i: &syn::ExprIf) -> Result<Vec<(Option<&Expr>, &Expr)>> {
    let first = (Some(&*i.cond), single(&i.then_branch)?);
    match &i.else_branch {
        Some((_, e)) => match &**e {
            Expr::If(next) => Ok([vec![first], branches(next)?].concat()),
            Expr::Block(b) => Ok(vec![first, (None, single(&b.block)?)]),
            e => Err(unsupported(e)),
        },
        None => Err(Error::new(i.span(), "`if` in a view needs an `else`")),
    }
}

/// The one expression a block holds.
fn single(b: &Block) -> Result<&Expr> {
    match b.stmts.as_slice() {
        [Stmt::Expr(e, None)] => Ok(e),
        _ => Err(Error::new(b.span(), "a view body must be a single expression")),
    }
}

fn unsupported(e: &Expr) -> Error {
    Error::new(e.span(), "a view can only contain primitives, #[view] functions, literals and if/else")
}
