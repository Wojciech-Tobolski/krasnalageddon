use crate::error::ApiError;

/// Validates WGS84 latitude and longitude (NFR2.5).
pub fn validate_coordinates(lat: f64, lon: f64) -> Result<(), ApiError> {
    if !lat.is_finite() || !(-90.0..=90.0).contains(&lat) {
        return Err(ApiError::bad_request(
            "invalid_coordinates",
            "Szerokość geograficzna (lat) musi mieścić się w zakresie [-90, 90].",
        ));
    }
    if !lon.is_finite() || !(-180.0..=180.0).contains(&lon) {
        return Err(ApiError::bad_request(
            "invalid_coordinates",
            "Długość geograficzna (lon) musi mieścić się w zakresie [-180, 180].",
        ));
    }
    Ok(())
}

/// Validates reported horizontal accuracy in metres.
pub fn validate_accuracy(accuracy_m: f32) -> Result<(), ApiError> {
    if !accuracy_m.is_finite() || accuracy_m < 0.0 {
        return Err(ApiError::unprocessable(
            "invalid_accuracy",
            "Dokładność pozycji (accuracy_m) musi być liczbą nieujemną.",
        ));
    }
    Ok(())
}

/// Validates reported age of a GPS fix in seconds.
pub fn validate_position_age(age_s: f64) -> Result<(), ApiError> {
    if !age_s.is_finite() || age_s < 0.0 {
        return Err(ApiError::unprocessable(
            "invalid_age",
            "Wiek odczytu pozycji (age_s) musi być liczbą nieujemną.",
        ));
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn accepts_valid_wroclaw_and_boundary_coordinates() {
        assert!(validate_coordinates(51.107383, 17.06014).is_ok());
        assert!(validate_coordinates(-90.0, -180.0).is_ok());
        assert!(validate_coordinates(90.0, 180.0).is_ok());
        assert!(validate_coordinates(0.0, 0.0).is_ok());
    }

    #[test]
    fn rejects_out_of_range_or_non_finite_coordinates() {
        for (lat, lon) in [
            (90.001, 17.0),
            (-90.1, 17.0),
            (51.1, 180.1),
            (51.1, -180.1),
            (f64::NAN, 17.0),
            (51.1, f64::INFINITY),
        ] {
            let err = validate_coordinates(lat, lon).unwrap_err();
            assert_eq!(err.code, "invalid_coordinates");
        }
    }

    #[test]
    fn validates_accuracy_and_age() {
        assert!(validate_accuracy(0.0).is_ok());
        assert!(validate_accuracy(12.5).is_ok());
        assert_eq!(
            validate_accuracy(-0.1).unwrap_err().code,
            "invalid_accuracy"
        );
        assert_eq!(
            validate_accuracy(f32::NAN).unwrap_err().code,
            "invalid_accuracy"
        );

        assert!(validate_position_age(0.0).is_ok());
        assert!(validate_position_age(3.5).is_ok());
        assert_eq!(validate_position_age(-1.0).unwrap_err().code, "invalid_age");
        assert_eq!(
            validate_position_age(f64::INFINITY).unwrap_err().code,
            "invalid_age"
        );
    }
}
