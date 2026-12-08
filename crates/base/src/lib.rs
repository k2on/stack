pub trait Platform {
    type Node;
    fn text(&mut self, s: &str) -> Self::Node;
    fn vstack(&mut self, children: Vec<Self::Node>) -> Self::Node;
    fn hstack(&mut self, children: Vec<Self::Node>) -> Self::Node;
}

pub trait View {
    fn build<P: Platform>(&self, p: &mut P, out: &mut Vec<P::Node>);
}

pub fn render<P: Platform>(v: &impl View, p: &mut P) -> Vec<P::Node> {
    let mut out = Vec::new();
    v.build(p, &mut out);
    out
}

pub struct Text(String);
pub struct VStack<C>(C);
pub struct HStack<C>(C);

pub fn text(s: impl Into<String>) -> Text { Text(s.into()) }
pub fn vstack<C: View>(c: C) -> VStack<C> { VStack(c) }
pub fn hstack<C: View>(c: C) -> HStack<C> { HStack(c) }

impl View for Text {
    fn build<P: Platform>(&self, p: &mut P, out: &mut Vec<P::Node>) { out.push(p.text(&self.0)) }
}
impl<C: View> View for VStack<C> {
    fn build<P: Platform>(&self, p: &mut P, out: &mut Vec<P::Node>) { let c = render(&self.0, p); out.push(p.vstack(c)) }
}
impl<C: View> View for HStack<C> {
    fn build<P: Platform>(&self, p: &mut P, out: &mut Vec<P::Node>) { let c = render(&self.0, p); out.push(p.hstack(c)) }
}

impl View for () {
    fn build<P: Platform>(&self, _: &mut P, _: &mut Vec<P::Node>) {}
}
macro_rules! tuple_view {
    ($($t:ident),+) => {
        #[allow(non_snake_case)]
        impl<$($t: View),+> View for ($($t,)+) {
            fn build<P: Platform>(&self, p: &mut P, out: &mut Vec<P::Node>) { let ($($t,)+) = self; $($t.build(p, out);)+ }
        }
    };
}
tuple_view!(A);
tuple_view!(A, B);
tuple_view!(A, B, C);
tuple_view!(A, B, C, D);
tuple_view!(A, B, C, D, E);
tuple_view!(A, B, C, D, E, F);
tuple_view!(A, B, C, D, E, F, G);
tuple_view!(A, B, C, D, E, F, G, H);
tuple_view!(A, B, C, D, E, F, G, H, I);
tuple_view!(A, B, C, D, E, F, G, H, I, J);
