pub struct Html;

impl base::Platform for Html {
    type Node = String;
    fn text(&mut self, s: &str) -> String {
        format!("<span>{}</span>", s.replace('&', "&amp;").replace('<', "&lt;").replace('>', "&gt;"))
    }
    fn vstack(&mut self, children: Vec<String>) -> String {
        format!("<div style=\"display:flex;flex-direction:column\">{}</div>", children.concat())
    }
    fn hstack(&mut self, children: Vec<String>) -> String {
        format!("<div style=\"display:flex;flex-direction:row\">{}</div>", children.concat())
    }
}
