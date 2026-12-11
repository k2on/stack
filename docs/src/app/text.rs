use ui::{View, view, text, vstack};

#[view]
pub fn page() -> View {
    vstack([text("Text"), text("Hello")])
}
