use ui::{Render, View, render};

pub fn primitives(view: &View, render: Render) -> Option<String> {
    let children = || view.children.iter().map(render).collect::<Vec<_>>().join("\n");
    match view.kind {
        "text" => Some(format!("Text({:?})", view.prop("value"))),
        "vstack" => Some(format!("VStack {{\n{}\n}}", children())),
        "hstack" => Some(format!("HStack {{\n{}\n}}", children())),
        _ => None,
    }
}

pub fn swiftui(view: &View) -> String { render(&[&primitives], view) }
