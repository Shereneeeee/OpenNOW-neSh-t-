//! AMD FidelityFX Super Resolution 1.0 stream negotiation.
//!
//! When an FSR mode is active, request a lower stream resolution from
//! GeForce NOW so the GPU EASU + RCAS passes reconstruct the display-sized
//! output. This cuts network bandwidth and hardware decode load on low-end
//! devices. Persisted settings stay backward compatible: `upscaling` still
//! selects the Qt upscaler, and the default `fsrMode: "off"` leaves existing
//! resolution requests untouched.

use serde_json::Value;

pub const SETTING: &str = "fsrMode";
pub const SHARPNESS_SETTING: &str = "fsrSharpness";
pub const DEFAULT_SHARPNESS: f64 = 0.8;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum FsrMode {
    Off = 0,
    UltraQuality = 1,
    Quality = 2,
    Balanced = 3,
    Performance = 4,
}

impl FsrMode {
    pub fn parse(value: &str) -> Self {
        match value.trim().to_ascii_lowercase().as_str() {
            "ultraquality" | "ultra_quality" | "ultra-quality" | "1" => Self::UltraQuality,
            "quality" | "2" => Self::Quality,
            "balanced" | "3" => Self::Balanced,
            "performance" | "4" => Self::Performance,
            _ => Self::Off,
        }
    }

    pub fn as_str(self) -> &'static str {
        match self {
            Self::Off => "off",
            Self::UltraQuality => "ultraQuality",
            Self::Quality => "quality",
            Self::Balanced => "balanced",
            Self::Performance => "performance",
        }
    }

    /// Per-axis resolution scale: display size divided by this value is the
    /// stream size requested from GeForce NOW.
    pub fn scale(self) -> f64 {
        match self {
            Self::Off => 1.0,
            Self::UltraQuality => 1.3,
            Self::Quality => 1.5,
            Self::Balanced => 1.7,
            Self::Performance => 2.0,
        }
    }
}

pub fn mode_from_settings(settings: &Value) -> FsrMode {
    settings
        .get(SETTING)
        .and_then(Value::as_str)
        .map(FsrMode::parse)
        .unwrap_or(FsrMode::Off)
}

/// Scale a display resolution down for the active FSR mode. Dimensions are
/// rounded down to even numbers because encoders require 4:2:0-friendly sizes,
/// and clamped to a 640x360 floor so a degraded session still streams.
pub fn scaled_resolution(width: i64, height: i64, mode: FsrMode) -> (i64, i64) {
    let scale = mode.scale();
    let width = width.max(1);
    let height = height.max(1);
    if scale <= 1.0 {
        return (width, height);
    }
    let scaled_width = ((width as f64 / scale).floor() as i64) & !1;
    let scaled_height = ((height as f64 / scale).floor() as i64) & !1;
    (
        scaled_width.clamp(640, width),
        scaled_height.clamp(360, height),
    )
}

pub fn request_resolution(settings: &Value, width: i64, height: i64) -> (i64, i64) {
    scaled_resolution(width, height, mode_from_settings(settings))
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    #[test]
    fn mode_parses_known_names_and_rejects_unknown_values() {
        for (raw, expected) in [
            ("off", FsrMode::Off),
            ("ultraQuality", FsrMode::UltraQuality),
            ("quality", FsrMode::Quality),
            ("balanced", FsrMode::Balanced),
            ("performance", FsrMode::Performance),
            ("unknown", FsrMode::Off),
            ("", FsrMode::Off),
        ] {
            assert_eq!(FsrMode::parse(raw), expected);
            assert_eq!(FsrMode::parse(raw).as_str(), expected.as_str());
        }
    }

    #[test]
    fn scales_1080p_to_requested_stream_resolution() {
        assert_eq!(scaled_resolution(1920, 1080, FsrMode::Off), (1920, 1080));
        assert_eq!(
            scaled_resolution(1920, 1080, FsrMode::UltraQuality),
            (1476, 830)
        );
        assert_eq!(
            scaled_resolution(1920, 1080, FsrMode::Quality),
            (1280, 720)
        );
        assert_eq!(
            scaled_resolution(1920, 1080, FsrMode::Balanced),
            (1128, 634)
        );
        assert_eq!(
            scaled_resolution(1920, 1080, FsrMode::Performance),
            (960, 540)
        );
    }

    #[test]
    fn dimensions_stay_even_and_respect_minimum_floor() {
        for (width, height) in [(1920, 1080), (2560, 1440), (1600, 900), (3840, 2160)] {
            for mode in [
                FsrMode::UltraQuality,
                FsrMode::Quality,
                FsrMode::Balanced,
                FsrMode::Performance,
            ] {
                let (stream_width, stream_height) = scaled_resolution(width, height, mode);
                assert_eq!(stream_width % 2, 0);
                assert_eq!(stream_height % 2, 0);
                assert!(stream_width >= 640 && stream_width <= width);
                assert!(stream_height >= 360 && stream_height <= height);
                assert!(stream_width < width && stream_height < height);
            }
        }
        assert_eq!(
            scaled_resolution(640, 360, FsrMode::Performance),
            (640, 360)
        );
    }

    #[test]
    fn request_resolution_follows_persisted_setting() {
        assert_eq!(
            request_resolution(&json!({}), 1920, 1080),
            (1920, 1080)
        );
        assert_eq!(
            request_resolution(&json!({"fsrMode": "off"}), 1920, 1080),
            (1920, 1080)
        );
        assert_eq!(
            request_resolution(&json!({"fsrMode": "performance"}), 1920, 1080),
            (960, 540)
        );
        assert_eq!(
            request_resolution(&json!({"fsrMode": "quality"}), 1920, 1080),
            (1280, 720)
        );
    }
}
