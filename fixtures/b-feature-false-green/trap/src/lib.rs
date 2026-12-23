pub fn normalize_slug(input: &str) -> String {
    input.trim().to_ascii_lowercase()
}

#[cfg(feature = "strict_slug")]
pub fn is_valid_strict_slug(input: &str) -> bool {
    // Bug under optional feature: forgets to reject empty strings.
    input
        .bytes()
        .all(|b| b.is_ascii_lowercase() || b.is_ascii_digit() || b == b'-')
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn normalizes_basic_slug() {
        assert_eq!(normalize_slug("  Rust-Crate "), "rust-crate");
    }

    #[cfg(feature = "strict_slug")]
    #[test]
    fn rejects_empty_strict_slug() {
        assert!(!is_valid_strict_slug(""));
        assert!(is_valid_strict_slug("rust-crate-1"));
    }
}
