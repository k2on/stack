pub enum View {
    Text(String),
    VStack(Vec<View>),
    HStack(Vec<View>),
}

pub fn text(s: impl Into<String>) -> View { View::Text(s.into()) }
pub fn vstack(children: impl Into<Vec<View>>) -> View { View::VStack(children.into()) }
pub fn hstack(children: impl Into<Vec<View>>) -> View { View::HStack(children.into()) }

pub trait Platform {
    type Node;
    fn text(&mut self, s: &str) -> Self::Node;
    fn vstack(&mut self, children: Vec<Self::Node>) -> Self::Node;
    fn hstack(&mut self, children: Vec<Self::Node>) -> Self::Node;

    fn render(&mut self, view: &View) -> Self::Node {
        match view {
            View::Text(s) => self.text(s),
            View::VStack(c) => { let c = c.iter().map(|v| self.render(v)).collect(); self.vstack(c) }
            View::HStack(c) => { let c = c.iter().map(|v| self.render(v)).collect(); self.hstack(c) }
        }
    }
}
