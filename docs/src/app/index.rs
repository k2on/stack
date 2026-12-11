use crate::Route;
use router::link;
use ui::{View, view, text, vstack};

#[view]
pub fn page() -> View {
    vstack([
        link(Route::Text, [text("Text")]),
        link(Route::Vstack, [text("VStack")]),
        link(Route::Hstack, [text("HStack")]),
    ])
}
