use crate::Route;
use router::link;
use ui::{View, text, vstack};

pub fn page() -> View {
    vstack([
        link(Route::Text.path(), text("Text")),
        link(Route::Vstack.path(), text("VStack")),
        link(Route::Hstack.path(), text("HStack")),
    ])
}
