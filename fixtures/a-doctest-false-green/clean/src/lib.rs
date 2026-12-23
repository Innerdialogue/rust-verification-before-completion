/// Clamps `value` to the inclusive range `[min, max]`.
///
/// # Examples
///
/// ```
/// assert_eq!(doctest_clean::clamp_inclusive(15, 0, 10), 10);
/// ```
pub fn clamp_inclusive(value: i32, min: i32, max: i32) -> i32 {
    if value < min {
        min
    } else if value > max {
        max
    } else {
        value
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn clamps_below_min() {
        assert_eq!(clamp_inclusive(-5, 0, 10), 0);
    }

    #[test]
    fn clamps_above_max() {
        assert_eq!(clamp_inclusive(15, 0, 10), 10);
    }
}
