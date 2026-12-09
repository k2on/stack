use std::any::Any;
use ui::View;

pub fn html(view: &View) -> String {
    html_with(view, &|_| panic!("no renderer for custom view"))
}

pub fn html_with(view: &View, custom: &dyn Fn(&dyn Any) -> String) -> String {
    let children = |c: &[View]| c.iter().map(|v| html_with(v, custom)).collect::<String>();
    match view {
        View::Text(s) => format!("<span>{}</span>", s.replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;")),
        View::VStack(c) => format!("<div style=\"display:flex;flex-direction:column\">{}</div>", children(c)),
        View::HStack(c) => format!("<div style=\"display:flex;flex-direction:row\">{}</div>", children(c)),
        View::Custom(x) => custom(x.as_ref()),
    }
}
