//! web platform backend.

use base::Platform;

pub struct WebPlatform;

impl Platform for WebPlatform {
    fn name(&self) -> &'static str {
        "web"
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn name() {
        assert_eq!(WebPlatform.name(), "web");
    }
}
