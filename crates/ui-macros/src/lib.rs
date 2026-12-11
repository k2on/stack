//! `#[view]` splits a view function into a fixed `TEMPLATE` and a `slots`
//! function that computes only what changes, so platforms can build the
//! shape ahead of time. `#[primitive]` does the same for the functions that
//! make the nodes themselves, so `#[view]` needs no list of primitives.
//!
//! In a view body, a call is a primitive or another `#[view]` function. Its
//! `[...]` arguments are children and the rest are values. `if`/`else`
//! chains pick between views.

use proc_macro::TokenStream;
use proc_macro2::TokenStream as Tokens;
use quote::{ToTokens, quote, quote_spanned};
use syn::{Block, Error, Expr, FnArg, ItemFn, Lit, Pat, PatType, Result, Stmt, spanned::Spanned};

#[proc_macro_attribute]
pub fn view(_: TokenStream, item: TokenStream) -> TokenStream {
    expand_view(syn::parse_macro_input!(item as ItemFn)).unwrap_or_else(Error::into_compile_error).into()
}

#[proc_macro_attribute]
pub fn primitive(_: TokenStream, item: TokenStream) -> TokenStream {
    expand_primitive(syn::parse_macro_input!(item as ItemFn)).unwrap_or_else(Error::into_compile_error).into()
}

fn expand_view(f: ItemFn) -> Result<Tokens> {
    let (vis, sig, block, name) = (&f.vis, &f.sig, &f.block, &f.sig.ident);
    let (template, slots) = node(single(block)?, 0)?;
    let names = params(sig)?.iter().map(|p| name_of(p)).collect::<Result<Vec<_>>>()?;
    let (generics, inputs) = (&sig.generics, &sig.inputs);
    Ok(quote! {
        #vis #sig { ::ui::instantiate(&#name::TEMPLATE, &#name::slots(#(#names),*)) }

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

/// A primitive's parameters with `View` in their type are its children;
/// the others are props named after the parameter.
fn expand_primitive(f: ItemFn) -> Result<Tokens> {
    let (vis, name) = (&f.vis, &f.sig.ident);
    let params = params(&f.sig)?;
    let is_children = |p: &PatType| p.ty.to_token_stream().into_iter().any(|t| t.to_string() == "View");
    let props: Vec<&PatType> = params.iter().copied().filter(|p| !is_children(p)).collect();
    let prop_names = props.iter().map(|p| name_of(p).map(|n| n.to_string())).collect::<Result<Vec<_>>>()?;
    let args = params.iter().map(|p| if is_children(p) { Ok(quote!(::std::vec::Vec::<::ui::View>::new())) } else { name_of(p).map(|n| quote!(#n)) }).collect::<Result<Vec<_>>>()?;
    let children = params.iter().any(|p| is_children(p)).then(|| quote!(::ui::Template::Children));
    let indexes = 0..props.len();
    let kind = name.to_string();
    Ok(quote! {
        #f

        #[doc(hidden)]
        #vis mod #name {
            #[allow(unused_imports)]
            use super::*;
            pub const TEMPLATE: ::ui::Template = ::ui::Template::Node {
                kind: #kind,
                props: &[#((#prop_names, ::ui::Prop::Slot(#indexes))),*],
                children: &[#children],
            };
            pub fn slots(#(#props),*) -> ::std::vec::Vec<::ui::Slot> {
                let view = super::#name(#(#args),*);
                ::std::vec![#(::ui::Slot::Text(view.prop(#prop_names).into())),*]
            }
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
            let path = &path.path;
            let (values, arrays): (Vec<&Expr>, Vec<&Expr>) = call.args.iter().partition(|a| !matches!(a, Expr::Array(_)));
            let literals = values.iter().map(|v| match v {
                Expr::Lit(l) if matches!(l.lit, Lit::Str(_)) => quote!(::std::option::Option::Some(#l)),
                _ => quote!(::std::option::Option::None),
            });
            let elems = arrays.iter().flat_map(|a| match a { Expr::Array(a) => a.elems.iter(), _ => unreachable!() });
            let (children, slots) = elems.into_iter().try_fold((vec![], vec![quote_spanned!(call.span()=> ::ui::Slot::Call(#path::slots(#(#values),*)))]), |(children, slots), e| {
                let (t, s) = node(e, first + slots.len())?;
                Ok::<_, Error>(([children, vec![t]].concat(), [slots, s].concat()))
            })?;
            Ok((quote!(::ui::Template::Call { slot: #first, template: &#path::TEMPLATE, literals: &[#(#literals),*], children: &[#(#children),*] }), slots))
        }
        _ => Err(unsupported(e)),
    }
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

fn params(sig: &syn::Signature) -> Result<Vec<&PatType>> {
    sig.inputs.iter().map(|arg| match arg {
        FnArg::Typed(t) => Ok(t),
        a => Err(Error::new(a.span(), "views can't take self")),
    }).collect()
}

fn name_of(p: &PatType) -> Result<&syn::Ident> {
    match &*p.pat { Pat::Ident(i) => Ok(&i.ident), p => Err(Error::new(p.span(), "use a plain name")) }
}

/// The one expression a block holds.
fn single(b: &Block) -> Result<&Expr> {
    match b.stmts.as_slice() {
        [Stmt::Expr(e, None)] => Ok(e),
        _ => Err(Error::new(b.span(), "a view body must be a single expression")),
    }
}

fn unsupported(e: &Expr) -> Error {
    Error::new(e.span(), "a view can only contain calls to primitives or #[view] functions, and if/else")
}
