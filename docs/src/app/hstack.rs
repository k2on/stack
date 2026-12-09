use ui::{View, hstack, text, vstack};

pub fn page() -> View {
    vstack([text("HStack"), hstack([text("One"), text("Two")])])
}
