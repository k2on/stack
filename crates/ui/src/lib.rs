pub use ui_macros::view;

#[derive(Clone, Debug, PartialEq)]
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

/// The fixed shape of a `#[view]` function. Only the slots change at run time.
#[derive(Debug)]
pub enum Template {
    Node { kind: &'static str, props: &'static [(&'static str, Prop)], children: &'static [Template] },
    /// Shows the branch the slot picks.
    If { slot: usize, branches: &'static [Template] },
    /// Another `#[view]` function, filled by the slots in its slot.
    Component { slot: usize, template: &'static Template },
}

#[derive(Debug)]
pub enum Prop {
    Text(&'static str),
    Slot(usize),
}

/// A value computed at run time for a template.
#[derive(Clone, Debug, PartialEq)]
pub enum Slot {
    Text(String),
    Branch(usize, Vec<Slot>),
    Component(Vec<Slot>),
}

/// Builds the view a template and its slots describe.
pub fn instantiate(template: &Template, slots: &[Slot]) -> View {
    match template {
        Template::Node { kind, props, children } => View {
            kind,
            props: props.iter().map(|(k, p)| (*k, match p {
                Prop::Text(s) => s.to_string(),
                Prop::Slot(i) => match &slots[*i] { Slot::Text(s) => s.clone(), s => panic!("expected text, got {s:?}") },
            })).collect(),
            children: children.iter().map(|c| instantiate(c, slots)).collect(),
        },
        Template::If { slot, branches } => match &slots[*slot] {
            Slot::Branch(i, s) => instantiate(&branches[*i], s),
            s => panic!("expected a branch, got {s:?}"),
        },
        Template::Component { slot, template } => match &slots[*slot] {
            Slot::Component(s) => instantiate(template, s),
            s => panic!("expected a component, got {s:?}"),
        },
    }
}

pub type Render<'a> = &'a dyn Fn(&View) -> String;
pub type Rule<'a> = &'a dyn Fn(&View, Render) -> Option<String>;

pub fn render(rules: &[Rule], view: &View) -> String {
    rules.iter()
        .find_map(|rule| rule(view, &|child| render(rules, child)))
        .unwrap_or_else(|| panic!("no renderer for {:?}", view.kind))
}
