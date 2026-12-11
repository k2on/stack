use ui::{Slot, Template, View, hstack, text, view, vstack};

#[view]
fn greeting(name: &str) -> View {
    hstack([text("Hello, "), text(name)])
}

#[view]
fn badge(n: u32) -> View {
    if n == 0 { text("none") } else if n == 1 { text("one") } else { vstack([text("many: "), text(n.to_string())]) }
}

#[view]
fn page(name: &str, n: u32) -> View {
    vstack([greeting(name), badge(n), text("end")])
}

#[test]
fn builds_the_same_view_as_plain_code() {
    for n in [0, 1, 7] {
        let badge = match n { 0 => text("none"), 1 => text("one"), _ => vstack([text("many: "), text(n.to_string())]) };
        assert_eq!(page("Ada", n), vstack([hstack([text("Hello, "), text("Ada")]), badge, text("end")]));
    }
}

#[test]
fn only_slots_change_at_run_time() {
    assert!(matches!(page::TEMPLATE, Template::Node { kind: "vstack", children: [Template::Component { slot: 0, .. }, Template::Component { slot: 1, .. }, Template::Node { kind: "text", .. }], .. }));
    assert!(matches!(badge::TEMPLATE, Template::If { slot: 0, branches: [_, _, _] }));
    assert_eq!(page::slots("Ada", 7), vec![
        Slot::Component(vec![Slot::Text("Ada".into())]),
        Slot::Component(vec![Slot::Branch(2, vec![Slot::Text("7".into())])]),
    ]);
}
