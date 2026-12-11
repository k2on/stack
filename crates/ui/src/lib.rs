extern crate self as ui;

pub use ui_macros::{primitive, view};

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

#[primitive]
pub fn text(value: impl Into<String>) -> View { View { kind: "text", props: vec![("value", value.into())], children: vec![] } }
#[primitive]
pub fn vstack(children: impl Into<Vec<View>>) -> View { View { kind: "vstack", props: vec![], children: children.into() } }
#[primitive]
pub fn hstack(children: impl Into<Vec<View>>) -> View { View { kind: "hstack", props: vec![], children: children.into() } }

/// The fixed shape of a `#[view]` or `#[primitive]` function. Only the
/// slots change at run time.
#[derive(Debug)]
pub enum Template {
    /// A node, as made by a primitive. `Slot(i)` props are its i-th argument.
    Node { kind: &'static str, props: &'static [(&'static str, Prop)], children: &'static [Template] },
    /// Shows the branch the slot picks.
    If { slot: usize, branches: &'static [Template] },
    /// A call to a primitive or `#[view]` function, which fills the slot.
    /// String-literal arguments are kept here, and `children` fill its
    /// `Children`.
    Call { slot: usize, template: &'static Template, literals: &'static [Option<&'static str>], children: &'static [Template] },
    /// Where a primitive puts the children it was called with.
    Children,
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
    Call(Vec<Slot>),
}

/// What a template is being built in: its slots, the literals it was called
/// with, and the children it was given along with where they come from.
struct Scope<'a> {
    slots: &'a [Slot],
    literals: &'a [Option<&'static str>],
    children: &'a [Template],
    parent: Option<&'a Scope<'a>>,
}

/// Builds the view a template and its slots describe.
pub fn instantiate(template: &Template, slots: &[Slot]) -> View {
    build(template, &Scope { slots, literals: &[], children: &[], parent: None }).remove(0)
}

fn build(template: &Template, scope: &Scope) -> Vec<View> {
    match template {
        Template::Node { kind, props, children } => vec![View {
            kind,
            props: props.iter().map(|(k, p)| (*k, match p {
                Prop::Text(s) => s.to_string(),
                Prop::Slot(i) => match (scope.literals.get(*i), &scope.slots[*i]) {
                    (Some(Some(s)), _) => s.to_string(),
                    (_, Slot::Text(s)) => s.clone(),
                    (_, s) => panic!("expected text, got {s:?}"),
                },
            })).collect(),
            children: children.iter().flat_map(|c| build(c, scope)).collect(),
        }],
        Template::If { slot, branches } => match &scope.slots[*slot] {
            Slot::Branch(i, slots) => build(&branches[*i], &Scope { slots, literals: &[], ..*scope }),
            s => panic!("expected a branch, got {s:?}"),
        },
        Template::Call { slot, template, literals, children } => match &scope.slots[*slot] {
            Slot::Call(slots) => build(template, &Scope { slots, literals, children, parent: Some(scope) }),
            s => panic!("expected a call, got {s:?}"),
        },
        Template::Children => {
            let parent = scope.parent.expect("children outside a call");
            scope.children.iter().flat_map(|c| build(c, parent)).collect()
        }
    }
}

pub type Render<'a> = &'a dyn Fn(&View) -> String;
pub type Rule<'a> = &'a dyn Fn(&View, Render) -> Option<String>;

pub fn render(rules: &[Rule], view: &View) -> String {
    rules.iter()
        .find_map(|rule| rule(view, &|child| render(rules, child)))
        .unwrap_or_else(|| panic!("no renderer for {:?}", view.kind))
}
