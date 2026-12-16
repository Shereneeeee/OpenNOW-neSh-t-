//! AMD FidelityFX Super Resolution 1.0 configuration and CPU constant setup.
//!
//! The EASU and RCAS uniform math is ported from the MIT-licensed
//! `ffx_fsr1.h`/`ffx_a.h` headers kept under `opennow-qt/shaders/fsr1/`
//! (GPUOpen-Effects/FidelityFX-FSR). Uniform outputs keep the bit-pattern
//! representation the shaders consume.

pub const DEFAULT_SHARPNESS: f32 = 0.8;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
#[repr(u32)]
pub enum FsrMode {
    Off = 0,
    UltraQuality = 1,
    Quality = 2,
    Balanced = 3,
    Performance = 4,
}

impl FsrMode {
    pub fn from_raw(value: u32) -> Option<Self> {
        match value {
            0 => Some(Self::Off),
            1 => Some(Self::UltraQuality),
            2 => Some(Self::Quality),
            3 => Some(Self::Balanced),
            4 => Some(Self::Performance),
            _ => None,
        }
    }

    pub fn from_name(value: &str) -> Self {
        match value.trim().to_ascii_lowercase().as_str() {
            "ultraquality" | "ultra_quality" | "ultra-quality" => Self::UltraQuality,
            "quality" => Self::Quality,
            "balanced" => Self::Balanced,
            "performance" => Self::Performance,
            _ => Self::Off,
        }
    }

    /// Display resolution divided by this factor is the requested stream size.
    pub fn scale(self) -> f32 {
        match self {
            Self::Off => 1.0,
            Self::UltraQuality => 1.3,
            Self::Quality => 1.5,
            Self::Balanced => 1.7,
            Self::Performance => 2.0,
        }
    }

    pub fn is_active(self) -> bool {
        self != Self::Off
    }
}

#[derive(Clone, Copy, Debug, PartialEq)]
pub struct FsrConfig {
    pub mode: FsrMode,
    /// RCAS sharpness in the inclusive `0.0..=1.0` range; `0.0` disables RCAS.
    pub sharpness: f32,
}

impl Default for FsrConfig {
    fn default() -> Self {
        Self {
            mode: FsrMode::Off,
            sharpness: DEFAULT_SHARPNESS,
        }
    }
}

impl FsrConfig {
    pub fn new(mode: FsrMode, sharpness: f32) -> Self {
        Self {
            mode,
            sharpness: if sharpness.is_finite() {
                sharpness.clamp(0.0, 1.0)
            } else {
                DEFAULT_SHARPNESS
            },
        }
    }

    pub fn from_raw(mode: u32, sharpness: f32) -> Option<Self> {
        FsrMode::from_raw(mode).map(|mode| Self::new(mode, sharpness))
    }

    /// RCAS reduction stops: 0 is maximum sharpness, 2 is minimum.
    pub fn rcas_stops(&self) -> f32 {
        (1.0 - self.sharpness) * 2.0
    }

    pub fn rcas_enabled(&self) -> bool {
        self.sharpness > 0.0
    }
}

/// GLES 3.0 (OpenGL ES 300) FP16 mediump EASU fragment shader source.
/// The platform renderer falls back to the normal `GL_LINEAR` sampler when
/// GLES 3.0, FP16 render targets, or the shader program are unavailable.
pub const GLES_EASU_SHADER: &str = r#"#version 300 es
precision mediump float;
precision mediump sampler2D;
uniform vec4 geometry;
uniform vec4 dimensions;
uniform sampler2D sourceTexture;
out vec4 fragColor;

vec3 easuTap(vec2 uv, vec2 texel, vec2 axis)
{
    vec2 base = floor(uv * dimensions.xy - 0.5) + 0.5;
    vec3 c = texture(sourceTexture, base * texel).rgb * 2.0;
    c += texture(sourceTexture, (base + vec2(axis.x, 0.0)) * texel).rgb;
    c += texture(sourceTexture, (base + vec2(0.0, axis.y)) * texel).rgb;
    c += texture(sourceTexture, (base + axis) * texel).rgb;
    return c * 0.2;
}

void main()
{
    vec2 uv = gl_FragCoord.xy / dimensions.zw;
    vec2 texel = 1.0 / dimensions.xy;
    vec2 p = uv * dimensions.xy;
    vec2 axis = (fract(p) - 0.5) * geometry.xy;
    vec3 color = easuTap(uv, texel, axis);
    if (any(isnan(color)) || any(isinf(color)))
        color = texture(sourceTexture, uv).rgb;
    fragColor = vec4(color, 1.0);
}
"#;

/// GLES 3.0 (OpenGL ES 300) FP16 mediump RCAS sharpening pass.
pub const GLES_RCAS_SHADER: &str = r#"#version 300 es
precision mediump float;
precision mediump sampler2D;
uniform vec4 geometry;
uniform vec4 dimensions;
uniform sampler2D sourceTexture;
out vec4 fragColor;

void main()
{
    vec2 uv = gl_FragCoord.xy / dimensions.zw;
    vec2 texel = 1.0 / dimensions.zw;
    vec3 center = texture(sourceTexture, uv).rgb;
    vec3 north = texture(sourceTexture, uv + vec2(0.0, texel.y)).rgb;
    vec3 south = texture(sourceTexture, uv - vec2(0.0, texel.y)).rgb;
    vec3 east = texture(sourceTexture, uv + vec2(texel.x, 0.0)).rgb;
    vec3 west = texture(sourceTexture, uv - vec2(texel.x, 0.0)).rgb;
    float sharpness = exp2(-clamp(geometry.w, 0.0, 16.0));
    vec3 sharpened = center + (center * 4.0 - north - south - east - west) * sharpness * 0.125;
    vec3 lobe = min(center, max(sharpened, max(max(north, south), max(east, west))));
    vec3 color = mix(center, lobe, sharpness);
    if (any(isnan(color)) || any(isinf(color)))
        color = center;
    fragColor = vec4(color, 1.0);
}
"#;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum GlesPath {
    Gles30Fp16,
    FallbackLinear,
}

/// Selects the runtime path without failing the stream. GLES 3.0 requires an
/// RGBA16F render-target-capable context; everything else uses GL_LINEAR.
pub fn choose_gles_path(major: u32, minor: u32, fp16_render_target: bool) -> GlesPath {
    if (major > 3 || (major == 3 && minor >= 0)) && fp16_render_target {
        GlesPath::Gles30Fp16
    } else {
        GlesPath::FallbackLinear
    }
}

/// Four `uvec4` uniform vectors consumed by the EASU fragment shader.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct FsrEasuConstants {
    pub con0: [u32; 4],
    pub con1: [u32; 4],
    pub con2: [u32; 4],
    pub con3: [u32; 4],
}

/// Port of `FsrEasuCon` (viewport -> output scale and input tap spacing).
pub fn easu_constants(
    input_viewport: (f32, f32),
    input_size: (f32, f32),
    output_size: (f32, f32),
) -> Option<FsrEasuConstants> {
    let (viewport_x, viewport_y) = input_viewport;
    let (input_x, input_y) = input_size;
    let (output_x, output_y) = output_size;
    if [viewport_x, viewport_y, input_x, input_y, output_x, output_y]
        .into_iter()
        .any(|value| !value.is_finite() || value <= 0.0)
    {
        return None;
    }
    let bits = f32::to_bits;
    let inv_input_x = 1.0 / input_x;
    let inv_input_y = 1.0 / input_y;
    Some(FsrEasuConstants {
        con0: [
            bits(viewport_x / output_x),
            bits(viewport_y / output_y),
            bits(0.5 * viewport_x / output_x - 0.5),
            bits(0.5 * viewport_y / output_y - 0.5),
        ],
        con1: [
            bits(inv_input_x),
            bits(inv_input_y),
            bits(inv_input_x),
            bits(-inv_input_y),
        ],
        con2: [
            bits(-inv_input_x),
            bits(2.0 * inv_input_y),
            bits(inv_input_x),
            bits(2.0 * inv_input_y),
        ],
        con3: [0, bits(4.0 * inv_input_y), 0, 0],
    })
}

/// One `uvec4` uniform consumed by the RCAS fragment shader.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct FsrRcasConstants {
    pub con: [u32; 4],
}

/// Port of `FsrRcasCon`: `stops` is an RCAS stop count (0 = maximum sharpness).
pub fn rcas_constants(stops: f32) -> FsrRcasConstants {
    let stops = if stops.is_finite() {
        stops.clamp(0.0, 16.0)
    } else {
        0.0
    };
    let sharpness = (-stops).exp2();
    let half = f32_to_f16(sharpness);
    FsrRcasConstants {
        con: [
            sharpness.to_bits(),
            (half as u32) | ((half as u32) << 16),
            0,
            0,
        ],
    }
}

fn f32_to_f16(value: f32) -> u16 {
    let bits = value.to_bits();
    let sign = ((bits >> 16) & 0x8000) as u16;
    let exponent = ((bits >> 23) & 0xff) as i32;
    let mantissa = bits & 0x007f_ffff;
    if exponent == 0xff {
        return sign | 0x7c00 | if mantissa != 0 { 0x200 } else { 0 };
    }
    let half_exponent = exponent - 127 + 15;
    if half_exponent >= 31 {
        return sign | 0x7c00;
    }
    if half_exponent <= 0 {
        if half_exponent < -10 {
            return sign;
        }
        let mantissa = (mantissa | 0x0080_0000) >> (1 - half_exponent);
        let rounded = mantissa + 0x0000_1000;
        return sign | ((rounded >> 13) as u16);
    }
    let mantissa = mantissa + 0x0000_0fff + ((mantissa >> 13) & 1);
    let mut half = (half_exponent as u16) << 10;
    half |= (mantissa >> 13) as u16;
    sign | half
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn mode_round_trips_and_scales() {
        for (raw, mode, scale) in [
            (0, FsrMode::Off, 1.0),
            (1, FsrMode::UltraQuality, 1.3),
            (2, FsrMode::Quality, 1.5),
            (3, FsrMode::Balanced, 1.7),
            (4, FsrMode::Performance, 2.0),
        ] {
            assert_eq!(FsrMode::from_raw(raw), Some(mode));
            assert!((mode.scale() - scale).abs() < f32::EPSILON);
        }
        assert_eq!(FsrMode::from_raw(5), None);
        assert_eq!(FsrMode::from_name("performance"), FsrMode::Performance);
        assert_eq!(FsrMode::from_name("unknown"), FsrMode::Off);
    }

    #[test]
    fn config_clamps_sharpness_and_derives_rcas_stops() {
        let config = FsrConfig::from_raw(4, 0.8).unwrap();
        assert_eq!(config.mode, FsrMode::Performance);
        assert!((config.rcas_stops() - 0.4).abs() < 1e-6);
        assert_eq!(FsrConfig::new(FsrMode::Quality, 3.0).sharpness, 1.0);
        assert_eq!(FsrConfig::new(FsrMode::Quality, -1.0).sharpness, 0.0);
        assert_eq!(
            FsrConfig::new(FsrMode::Quality, f32::NAN).sharpness,
            DEFAULT_SHARPNESS
        );
        assert_eq!(FsrConfig::from_raw(9, 0.5), None);
        assert!(!FsrConfig::new(FsrMode::Quality, 0.0).rcas_enabled());
    }

    #[test]
    fn easu_constants_match_header_math() {
        let con = easu_constants((1280.0, 720.0), (1280.0, 720.0), (1920.0, 1080.0)).unwrap();
        assert_eq!(con.con0[0], f32::to_bits(1280.0 / 1920.0));
        assert_eq!(con.con0[1], f32::to_bits(720.0 / 1080.0));
        assert_eq!(con.con0[2], f32::to_bits(0.5 * 1280.0 / 1920.0 - 0.5));
        assert_eq!(con.con0[3], f32::to_bits(0.5 * 720.0 / 1080.0 - 0.5));
        assert_eq!(con.con1[0], f32::to_bits(1.0 / 1280.0));
        assert_eq!(con.con1[1], f32::to_bits(1.0 / 720.0));
        assert_eq!(con.con1[3], f32::to_bits(-1.0 / 720.0));
        assert_eq!(con.con2[0], f32::to_bits(-1.0 / 1280.0));
        assert_eq!(con.con2[3], f32::to_bits(2.0 / 720.0));
        assert_eq!(con.con3, [0, f32::to_bits(4.0 / 720.0), 0, 0]);
        assert_eq!(easu_constants((0.0, 720.0), (1280.0, 720.0), (1920.0, 1080.0)), None);
    }

    #[test]
    fn rcas_constants_pack_half2_sharpness() {
        let max = rcas_constants(0.0);
        assert_eq!(max.con[0], 1.0f32.to_bits());
        assert_eq!(max.con[1], 0x3c00_3c00);
        assert_eq!(&max.con[2..], &[0, 0]);
        let soft = rcas_constants(2.0);
        assert_eq!(soft.con[0], 0.25f32.to_bits());
        assert_eq!(soft.con[1], 0x3400_3400);
        let stops = FsrConfig::new(FsrMode::Performance, 0.8).rcas_stops();
        let cons = rcas_constants(stops);
        let sharpness = f32::from_bits(cons.con[0]);
        assert!((sharpness - (-0.4f32).exp2()).abs() < 1e-6);
    }

    #[test]
    fn gles_shaders_are_gles30_fp16_mediump_and_fallback_is_explicit() {
        for shader in [GLES_EASU_SHADER, GLES_RCAS_SHADER] {
            assert!(shader.starts_with("#version 300 es\nprecision mediump float;"));
            assert!(shader.contains("uniform sampler2D sourceTexture;"));
            assert!(shader.contains("out vec4 fragColor;"));
        }
        assert_eq!(choose_gles_path(3, 0, true), GlesPath::Gles30Fp16);
        assert_eq!(choose_gles_path(3, 2, true), GlesPath::Gles30Fp16);
        assert_eq!(choose_gles_path(3, 0, false), GlesPath::FallbackLinear);
        assert_eq!(choose_gles_path(2, 0, true), GlesPath::FallbackLinear);
    }

    #[test]
    fn scalar_half_conversion_handles_common_values() {
        assert_eq!(f32_to_f16(1.0), 0x3c00);
        assert_eq!(f32_to_f16(0.5), 0x3800);
        assert_eq!(f32_to_f16(0.0), 0x0000);
        assert_eq!(f32_to_f16(0.25), 0x3400);
        assert_eq!(f32_to_f16(65504.0), 0x7bff);
    }
}
