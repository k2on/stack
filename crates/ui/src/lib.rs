use std::any::Any;

pub enum View {
    Text(String),
    VStack(Vec<View>),
    HStack(Vec<View>),
    Custom(Box<dyn Any>),
}

pub fn text(s: impl Into<String>) -> View { View::Text(s.into()) }
pub fn vstack(children: impl Into<Vec<View>>) -> View { View::VStack(children.into()) }
pub fn hstack(children: impl Into<Vec<View>>) -> View { View::HStack(children.into()) }
