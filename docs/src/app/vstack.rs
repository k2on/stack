use ui::{View, text, vstack};

pub fn page() -> View {
    vstack([text("VStack"), vstack([text("One"), text("Two")])])
}
