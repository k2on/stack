use ui_base::View;

pub fn html(view: &View) -> String {
    match view {
        View::Text(s) => format!("<span>{}</span>", s.replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;")),
        View::VStack(c) => format!("<div style=\"display:flex;flex-direction:column\">{}</div>", c.iter().map(html).collect::<String>()),
        View::HStack(c) => format!("<div style=\"display:flex;flex-direction:row\">{}</div>", c.iter().map(html).collect::<String>()),
    }
}
