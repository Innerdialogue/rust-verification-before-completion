/// Retry limits used by [`format_retries`].
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RetryPolicy {
    pub max_retries: u32,
}

/// Formats a retry budget as a short label.
///
/// See [`RetryPolicy`] for configuration details.
pub fn format_retries(policy: RetryPolicy) -> String {
    format!("{} retries", policy.max_retries)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn formats_retry_count() {
        assert_eq!(format_retries(RetryPolicy { max_retries: 3 }), "3 retries");
    }
}
