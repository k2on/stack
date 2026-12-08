pub struct SwiftUi;

impl base::Platform for SwiftUi {
    type Node = String;
    fn text(&mut self, s: &str) -> String { format!("Text({s:?})") }
    fn vstack(&mut self, children: Vec<String>) -> String { format!("VStack {{\n{}\n}}", children.join("\n")) }
    fn hstack(&mut self, children: Vec<String>) -> String { format!("HStack {{\n{}\n}}", children.join("\n")) }
}
