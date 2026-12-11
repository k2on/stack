use ui::{View, view, hstack, text, vstack};

#[view]
pub fn page() -> View {
    vstack([text("HStack"), hstack([text("One"), text("Two")])])
}
