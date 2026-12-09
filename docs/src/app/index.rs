use ui::{View, text, vstack};

pub fn page() -> View {
    vstack([text("Text"), text("VStack"), text("HStack")])
}
