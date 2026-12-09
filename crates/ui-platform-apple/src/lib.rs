use ui::View;

pub fn swiftui(view: &View) -> String {
    match view {
        View::Text(s) => format!("Text({s:?})"),
        View::VStack(c) => format!("VStack {{\n{}\n}}", c.iter().map(swiftui).collect::<Vec<_>>().join("\n")),
        View::HStack(c) => format!("HStack {{\n{}\n}}", c.iter().map(swiftui).collect::<Vec<_>>().join("\n")),
        View::Custom(_) => unimplemented!("custom views"),
    }
}
