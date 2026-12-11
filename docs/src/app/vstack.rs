use ui::{View, view, text, vstack};

#[view]
pub fn page() -> View {
    vstack([text("VStack"), vstack([text("One"), text("Two")])])
}
