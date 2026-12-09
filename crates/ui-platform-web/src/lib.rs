use ui::{Render, View, render};

pub fn primitives(view: &View, render: Render) -> Option<String> {
    let children = || view.children.iter().map(render).collect::<String>();
    match view.kind {
        "text" => Some(format!("<span>{}</span>", view.prop("value").replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;"))),
        "vstack" => Some(format!("<div style=\"display:flex;flex-direction:column\">{}</div>", children())),
        "hstack" => Some(format!("<div style=\"display:flex;flex-direction:row\">{}</div>", children())),
        _ => None,
    }
}

pub fn html(view: &View) -> String { render(&[&primitives], view) }
