//! Platform-independent core shared by every platform crate.

/// Implemented by each platform backend.
pub trait Platform {
    fn name(&self) -> &'static str;
}

#[cfg(test)]
mod tests {
    use super::*;

    struct Dummy;
    impl Platform for Dummy {
        fn name(&self) -> &'static str {
            "dummy"
        }
    }

    #[test]
    fn platform_name() {
        assert_eq!(Dummy.name(), "dummy");
    }
}
