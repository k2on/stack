//! ios platform backend.

use base::Platform;

pub struct IosPlatform;

impl Platform for IosPlatform {
    fn name(&self) -> &'static str {
        "ios"
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn name() {
        assert_eq!(IosPlatform.name(), "ios");
    }
}
