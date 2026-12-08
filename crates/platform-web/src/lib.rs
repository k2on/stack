use web_sys::{Document, Element};

pub struct Web(pub Document);

impl Web {
    fn stack(&self, direction: &str, children: Vec<Element>) -> Element {
        let el = self.0.create_element("div").unwrap();
        el.set_attribute("style", &format!("display:flex;flex-direction:{direction}")).unwrap();
        for c in children { el.append_child(&c).unwrap(); }
        el
    }
}

impl base::Platform for Web {
    type Node = Element;
    fn text(&mut self, s: &str) -> Element {
        let el = self.0.create_element("span").unwrap();
        el.set_text_content(Some(s));
        el
    }
    fn vstack(&mut self, children: Vec<Element>) -> Element { self.stack("column", children) }
    fn hstack(&mut self, children: Vec<Element>) -> Element { self.stack("row", children) }
}
