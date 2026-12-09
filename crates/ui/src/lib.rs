pub struct View {
    pub kind: &'static str,
    pub props: Vec<(&'static str, String)>,
    pub children: Vec<View>,
}

impl View {
    pub fn prop(&self, key: &str) -> &str {
        self.props.iter().find(|(k, _)| *k == key).map_or("", |(_, v)| v)
    }
}

pub fn text(s: impl Into<String>) -> View { View { kind: "text", props: vec![("value", s.into())], children: vec![] } }
pub fn vstack(children: impl Into<Vec<View>>) -> View { View { kind: "vstack", props: vec![], children: children.into() } }
pub fn hstack(children: impl Into<Vec<View>>) -> View { View { kind: "hstack", props: vec![], children: children.into() } }

pub type Render<'a> = &'a dyn Fn(&View) -> String;
pub type Rule<'a> = &'a dyn Fn(&View, Render) -> Option<String>;

pub fn render(rules: &[Rule], view: &View) -> String {
    rules.iter()
        .find_map(|rule| rule(view, &|child| render(rules, child)))
        .unwrap_or_else(|| panic!("no renderer for {:?}", view.kind))
}
