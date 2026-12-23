/// Formats a retry budget as a short label.
///
/// See [`RetryPolicy`] for configuration details.
pub fn format_retries(max_retries: u32) -> String {
    format!("{max_retries} retries")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn formats_retry_count() {
        assert_eq!(format_retries(3), "3 retries");
    }
}
