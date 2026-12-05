//! The decision logic: device signals in, safe performance settings out.
//!
//! 1. A STATIC score (0..100) from what the phone is: RAM, CPU cores/frequency, Android version,
//!    mixed with the hardware database hint and a small measured speed test.
//! 2. The static score gives a TIER: 0 nano, 1 low, 2 mid, 3 high, 4 flagship.
//! 3. LIVE pressure (heat, battery saver, low battery, memory pressure) and the frame governor lower
//!    the effective tier temporarily. They can never raise it above the static tier.
//! 4. Every setting is a table lookup on the effective tier, so behaviour is easy to reason about.
//!
//! Nothing here depends on a known Android version or a known chip: unknown values fall back to
//! cautious defaults.

use crate::governor::{Governor, MAX_LEVEL};
use crate::signals::Signals;
use crate::socdb;
use crate::wire::Out;

pub const TIER_NAMES: [&str; 5] = ["nano", "low", "mid", "high", "flagship"];
pub const BRAIN_VERSION: &str = "1.0.0";

#[derive(Clone, Debug)]
pub struct Decision {
    pub tier: u8,
    pub eff_tier: u8,
    pub score: i32,
    pub confidence: i32,
    pub matched_id: String,
    pub matched_name: String,
    pub soc_class: i32, // -1 = no database match
    pub quality: i32,   // 0..100, includes live pressure
    pub governor_level: i32,
    pub pressure_steps: i32,
    // knobs
    pub target_fps: i32,
    pub frame_pacing_fps: i32,
    pub anim_scale_pct: i32,
    pub effects: i32,
    pub image_cache_mb: i32,
    pub thumb_px: i32,
    pub list_prefetch: i32,
    pub decode_threads: i32,
    pub demux_mb: i32,
    pub readahead_s: i32,
    pub audio_buffer_s: f32,
    pub vlc_caching_ms: i32,
    pub fast_decode: bool,
    pub prefer_light_engine: bool,
    pub visualizer_fps: i32,
    pub bg_workers: i32,
    pub flags: String,
    pub reasons: Vec<&'static str>,
}

// ---------------------------------------------------------------------------------------------
// static score
// ---------------------------------------------------------------------------------------------

fn interp(table: &[(f32, f32)], x: f32) -> f32 {
    let first = table[0];
    if x <= first.0 {
        return first.1;
    }
    for w in table.windows(2) {
        let (x0, y0) = w[0];
        let (x1, y1) = w[1];
        if x <= x1 {
            return y0 + (y1 - y0) * (x - x0) / (x1 - x0);
        }
    }
    table[table.len() - 1].1
}

const RAM_TABLE: [(f32, f32); 9] = [
    (512.0, 2.0),
    (1024.0, 8.0),
    (2048.0, 22.0),
    (3072.0, 36.0),
    (4096.0, 48.0),
    (6144.0, 64.0),
    (8192.0, 76.0),
    (12288.0, 88.0),
    (16384.0, 96.0),
];

const CORE_TABLE: [(f32, f32); 7] = [
    (1.0, 0.0),
    (2.0, 8.0),
    (4.0, 28.0),
    (6.0, 45.0),
    (8.0, 58.0),
    (10.0, 70.0),
    (12.0, 80.0),
];

const CLASS_POINTS: [f32; 5] = [10.0, 28.0, 48.0, 68.0, 88.0];

pub struct StaticResult {
    pub score: i32,
    pub confidence: i32,
    pub soc: Option<socdb::SocMatch>,
    pub reasons: Vec<&'static str>,
}

pub fn static_score(s: &Signals) -> StaticResult {
    let mut reasons: Vec<&'static str> = Vec::new();
    let mut confidence = 40;

    // RAM: the strongest single predictor of how an Android app feels
    let ram_known = s.ram_total_mb > 0;
    let ram_mb = if ram_known { s.ram_total_mb as f32 } else { 3072.0 };
    let ram_pts = interp(&RAM_TABLE, ram_mb);
    if !ram_known {
        confidence -= 15;
    }

    // CPU: core count (concave) and highest frequency
    let cores = if s.cores > 0 { s.cores as f32 } else { 4.0 };
    let core_pts = interp(&CORE_TABLE, cores);
    let freq_pts = if s.cpu_max_khz > 0 {
        (((s.cpu_max_khz as f32 / 1_000_000.0) - 0.8) / 2.6 * 100.0).clamp(0.0, 100.0)
    } else {
        40.0
    };
    let cpu_pts = 0.55 * freq_pts + 0.45 * core_pts;

    // Android version as an age proxy (21 = oldest supported, 34+ = new)
    let api_pts = if s.api > 0 {
        (((s.api - 21) as f32) / 13.0 * 100.0).clamp(0.0, 100.0)
    } else {
        50.0
    };

    let mut score = 0.50 * ram_pts + 0.35 * cpu_pts + 0.15 * api_pts;

    // hardware database hint (never trusted alone)
    let soc = socdb::find(s);
    let is_emulator = soc.as_ref().map(|m| m.soc.has_flag('E')).unwrap_or(false);
    if let Some(m) = &soc {
        if is_emulator {
            reasons.push("emulator");
        } else {
            let class_pts = CLASS_POINTS[(m.soc.class as usize).min(4)];
            score = score * 0.55 + class_pts * 0.45;
            confidence = match m.strength {
                100 => 85,
                80 => 75,
                _ => 55,
            };
            if m.soc.has_flag('T') {
                score -= 3.0;
                reasons.push("throttle_prone_soc");
            }
            if m.soc.has_flag('G') {
                reasons.push("weak_gpu");
            }
        }
    } else {
        reasons.push("unknown_soc");
    }

    // measured reality check: pulls the score toward the measured speed, at most +-8 points
    if s.bench >= 0 {
        let pull = ((s.bench as f32 - score) * 0.2).clamp(-8.0, 8.0);
        score += pull;
        confidence += 10;
    }

    // brand and 32-bit
    score += socdb::brand_delta(s) as f32;
    if s.is_32bit_only() {
        score -= 6.0;
        reasons.push("32bit_only");
    }

    // hard ceilings: Android Go and tiny RAM are always treated as weak
    if s.low_ram {
        score = score.min(30.0);
        reasons.push("android_go");
    }
    if ram_known && s.ram_total_mb < 1100 {
        score = score.min(18.0);
        reasons.push("tiny_ram");
    }

    StaticResult {
        score: score.round().clamp(0.0, 100.0) as i32,
        confidence: confidence.clamp(0, 100),
        soc,
        reasons,
    }
}

pub fn tier_from_score(score: i32) -> u8 {
    match score {
        i32::MIN..=19 => 0,
        20..=39 => 1,
        40..=59 => 2,
        60..=79 => 3,
        _ => 4,
    }
}

// ---------------------------------------------------------------------------------------------
// live pressure
// ---------------------------------------------------------------------------------------------

/// Returns (steps to lower the tier, reasons). Heat, saver, battery and memory add up, capped at 3.
pub fn pressure_steps(s: &Signals, reasons: &mut Vec<&'static str>) -> i32 {
    let mut steps = 0;

    // heat: the official thermal status when Android has one (API 29+), battery temperature otherwise
    let mut heat = match s.thermal {
        0 | 1 => 0,
        2 => 1,
        3 => 2,
        _ => 3,
    };
    if heat == 0 && (s.api == 0 || s.api < 29) && s.temp_c10 >= 0 {
        heat = if s.temp_c10 >= 450 {
            2
        } else if s.temp_c10 >= 420 {
            1
        } else {
            0
        };
    }
    if heat >= 2 {
        reasons.push("very_hot");
    } else if heat == 1 {
        reasons.push("hot");
    }
    steps += heat;

    if s.power_save {
        steps += 1;
        reasons.push("power_save");
    }
    if s.battery_pct >= 0 && s.battery_pct <= 15 && !s.charging {
        steps += 1;
        reasons.push("low_battery");
    }
    match s.mem_pressure {
        1 => {
            steps += 1;
            reasons.push("mem_pressure");
        }
        2 => {
            steps += 2;
            reasons.push("mem_pressure");
        }
        _ => {}
    }
    if s.ram_avail_mb > 0 && s.ram_avail_mb < 250 {
        steps += 1;
        reasons.push("tight_ram");
    }
    steps.min(3)
}

// ---------------------------------------------------------------------------------------------
// knob tables (index = effective tier 0..4)
// ---------------------------------------------------------------------------------------------

const ANIM_SCALE: [i32; 5] = [40, 65, 85, 100, 100];
const EFFECTS: [i32; 5] = [0, 0, 1, 2, 3];
const IMAGE_CACHE_MB: [i32; 5] = [6, 12, 24, 48, 96];
const THUMB_PX: [i32; 5] = [96, 128, 160, 240, 320];
const LIST_PREFETCH: [i32; 5] = [4, 8, 12, 20, 32];
const DECODE_THREADS: [i32; 5] = [1, 2, 3, 4, 0];
const DEMUX_MB: [i32; 5] = [16, 24, 64, 96, 128];
const READAHEAD_S: [i32; 5] = [8, 10, 20, 25, 30];
const VLC_MS: [i32; 5] = [800, 1000, 1500, 1800, 2000];
const VIS_FPS: [i32; 5] = [15, 20, 30, 45, 60];
const BG_WORKERS: [i32; 5] = [1, 1, 2, 3, 4];

fn fps_for(eff_tier: usize, refresh_hz: i32, constrained: bool) -> i32 {
    let refresh = if refresh_hz >= 24 { refresh_hz } else { 60 };
    let base = match eff_tier {
        0 | 1 => 30,
        2 | 3 => 60,
        _ => refresh.clamp(60, 120),
    };
    let capped = if constrained && base > 60 { 60 } else { base };
    capped.min(refresh.max(30)).max(24)
}

// ---------------------------------------------------------------------------------------------
// the decision
// ---------------------------------------------------------------------------------------------

pub fn decide(gov: &mut Governor, s: &Signals) -> Decision {
    let st = static_score(s);
    let tier = tier_from_score(st.score);
    let mut reasons = st.reasons.clone();

    let pressure = pressure_steps(s, &mut reasons);
    let tier_after_pressure = (tier as i32 - pressure).max(0);

    // frame budget for the fps the phone would get right now
    let constrained_pre = pressure > 0;
    let fps_pre = fps_for(tier_after_pressure as usize, s.refresh_hz, constrained_pre);
    let budget_ms10 = 10_000 / fps_pre.max(1);
    let sensitive = st.soc.as_ref().map(|m| m.soc.has_flag('T')).unwrap_or(false);
    let max_level = tier_after_pressure.min(MAX_LEVEL);
    let level = gov.update(
        s.now_ms,
        s.frames_valid,
        s.frame_seq,
        s.frame_p95_ms10,
        s.frame_drop_pct,
        budget_ms10,
        sensitive,
        max_level,
    );
    if level > 0 {
        reasons.push("governor_down");
    }

    let eff = (tier_after_pressure - level).max(0) as usize;
    let constrained = pressure > 0 || level > 0;
    let weak_gpu = st.soc.as_ref().map(|m| m.soc.has_flag('G')).unwrap_or(false);

    let target_fps = fps_for(eff, s.refresh_hz, constrained);
    let frame_pacing_fps = if eff <= 1 || constrained && eff <= 2 { 30 } else { 60 };

    let mut effects = EFFECTS[eff];
    if weak_gpu {
        effects = effects.min(1);
    }

    let mut image_cache_mb = IMAGE_CACHE_MB[eff];
    let mut demux_mb = DEMUX_MB[eff];
    let mut readahead_s = READAHEAD_S[eff];
    let mut vlc_ms = VLC_MS[eff];
    if s.ram_avail_mb > 0 {
        // never ask for more than a share of what is free right now
        image_cache_mb = image_cache_mb.min((s.ram_avail_mb / 6).max(4));
        demux_mb = demux_mb.min((s.ram_avail_mb / 4).max(16));
    }
    if s.mem_pressure > 0 || (s.ram_avail_mb > 0 && s.ram_avail_mb < 300) {
        demux_mb = 16;
        readahead_s = 8;
        vlc_ms = 800;
    }

    let mut decode_threads = DECODE_THREADS[eff];
    if s.cores > 0 {
        let max_threads = (s.cores - 1).max(1);
        if decode_threads == 0 && s.cores <= 4 {
            decode_threads = max_threads.min(3);
        } else if decode_threads > 0 {
            decode_threads = decode_threads.min(max_threads);
        }
    }

    let fast_decode = eff == 0 || s.thermal >= 3 || (constrained && tier <= 1);
    let prefer_light_engine = eff <= 1 || constrained;

    let (matched_id, matched_name, soc_class, flags) = match &st.soc {
        Some(m) => (m.soc.id.clone(), m.soc.name.clone(), m.soc.class as i32, m.soc.flags.clone()),
        None => (String::from("none"), String::new(), -1, String::new()),
    };

    let quality = (st.score - 12 * (pressure + level)).clamp(0, 100);

    Decision {
        tier,
        eff_tier: eff as u8,
        score: st.score,
        confidence: st.confidence,
        matched_id,
        matched_name,
        soc_class,
        quality,
        governor_level: level,
        pressure_steps: pressure,
        target_fps,
        frame_pacing_fps,
        anim_scale_pct: ANIM_SCALE[eff],
        effects,
        image_cache_mb,
        thumb_px: THUMB_PX[eff],
        list_prefetch: LIST_PREFETCH[eff],
        decode_threads,
        demux_mb,
        readahead_s,
        audio_buffer_s: 1.0, // kept generous on purpose: a bigger audio buffer hides timestamp gaps
        vlc_caching_ms: vlc_ms,
        fast_decode,
        prefer_light_engine,
        visualizer_fps: VIS_FPS[eff],
        bg_workers: BG_WORKERS[eff],
        flags,
        reasons,
    }
}

impl Decision {
    pub fn to_text(&self) -> String {
        let mut o = Out::new();
        o.put_s("brain", BRAIN_VERSION);
        o.put_i("tier", self.tier as i64);
        o.put_s("tier_name", TIER_NAMES[(self.tier as usize).min(4)]);
        o.put_i("eff_tier", self.eff_tier as i64);
        o.put_s("eff_tier_name", TIER_NAMES[(self.eff_tier as usize).min(4)]);
        o.put_i("score", self.score as i64);
        o.put_i("confidence", self.confidence as i64);
        o.put_s("matched", &self.matched_id);
        o.put_s("matched_name", &self.matched_name);
        o.put_i("soc_class", self.soc_class as i64);
        o.put_s("flags", &self.flags);
        o.put_i("quality", self.quality as i64);
        o.put_i("governor_level", self.governor_level as i64);
        o.put_i("pressure_steps", self.pressure_steps as i64);
        o.put_i("target_fps", self.target_fps as i64);
        o.put_i("frame_pacing_fps", self.frame_pacing_fps as i64);
        o.put_i("anim_scale_pct", self.anim_scale_pct as i64);
        o.put_i("effects", self.effects as i64);
        o.put_i("image_cache_mb", self.image_cache_mb as i64);
        o.put_i("thumb_px", self.thumb_px as i64);
        o.put_i("list_prefetch", self.list_prefetch as i64);
        o.put_i("decode_threads", self.decode_threads as i64);
        o.put_i("demux_mb", self.demux_mb as i64);
        o.put_i("readahead_s", self.readahead_s as i64);
        o.put_f("audio_buffer_s", self.audio_buffer_s);
        o.put_i("vlc_caching_ms", self.vlc_caching_ms as i64);
        o.put_i("fast_decode", self.fast_decode as i64);
        o.put_i("prefer_light_engine", self.prefer_light_engine as i64);
        o.put_i("visualizer_fps", self.visualizer_fps as i64);
        o.put_i("bg_workers", self.bg_workers as i64);
        o.put_s("reasons", &self.reasons.join(","));
        o.into_string()
    }
}

#[cfg(test)]
pub mod tests {
    use super::*;

    pub fn phone(api: i32, ram: i32, cores: i32, khz: i32) -> Signals {
        Signals {
            api,
            ram_total_mb: ram,
            cores,
            cpu_max_khz: khz,
            abis: "arm64-v8a,armeabi-v7a".into(),
            battery_pct: 80,
            refresh_hz: 60,
            ..Default::default()
        }
    }

    fn run(s: &Signals) -> Decision {
        decide(&mut Governor::default(), s)
    }

    // ----- archetypes: a real-world sanity ladder -----

    #[test]
    fn archetype_entry_android_go() {
        let mut s = phone(30, 1800, 8, 1_600_000);
        s.low_ram = true;
        s.platform = "mt6762".into();
        let d = run(&s);
        assert!(d.tier <= 1, "Go phone got tier {} (score {})", d.tier, d.score);
        assert_eq!(d.target_fps, 30);
        assert!(d.fast_decode == (d.eff_tier == 0) || d.eff_tier <= 1);
    }

    #[test]
    fn archetype_old_1gb_phone_is_nano() {
        let mut s = phone(21, 900, 4, 1_200_000);
        s.platform = "msm8916".into();
        s.abis = "armeabi-v7a,armeabi".into();
        let d = run(&s);
        assert_eq!(d.tier, 0, "score {}", d.score);
        assert_eq!(d.effects, 0);
        assert!(d.prefer_light_engine);
        assert!(d.anim_scale_pct < 60);
    }

    #[test]
    fn archetype_budget_2gb_octa_core_is_low() {
        let s = phone(30, 1800, 8, 1_800_000);
        let d = run(&s);
        assert_eq!(d.tier, 1, "score {}", d.score);
    }

    #[test]
    fn archetype_midrange_6gb_is_mid() {
        let mut s = phone(33, 5500, 8, 2_400_000);
        s.platform = "sm6225".into(); // Snapdragon 680 class
        let d = run(&s);
        assert_eq!(d.tier, 2, "score {}", d.score);
    }

    #[test]
    fn archetype_upper_mid_8gb_is_high() {
        let mut s = phone(34, 7500, 8, 2_800_000);
        s.platform = "sm7325".into(); // Snapdragon 778G
        let d = run(&s);
        assert_eq!(d.tier, 3, "score {}", d.score);
    }

    #[test]
    fn archetype_flagship_is_flagship() {
        let mut s = phone(36, 11500, 8, 4_200_000);
        s.soc_model = "SM8750".into();
        s.refresh_hz = 120;
        let d = run(&s);
        assert_eq!(d.tier, 4, "score {}", d.score);
        assert_eq!(d.target_fps, 120);
        assert_eq!(d.effects, 3);
    }

    #[test]
    fn unknown_future_chip_and_android_still_work() {
        let mut s = phone(41, 16000, 10, 4_500_000);
        s.soc_model = "ZX9000-NEXT".into();
        let d = run(&s);
        assert!(d.tier >= 3, "score {}", d.score);
        assert_eq!(d.matched_id, "none");
    }

    #[test]
    fn nothing_known_gives_a_cautious_middle() {
        let d = run(&Signals::default());
        assert!(d.tier <= 2);
        assert!(d.confidence <= 40);
    }

    // ----- safety properties -----

    #[test]
    fn more_ram_never_lowers_the_score() {
        let rams = [512, 1024, 1500, 2048, 3000, 4096, 6000, 8192, 12288, 16384];
        for cores in [2, 4, 8, 10] {
            for api in [21, 26, 30, 34, 37] {
                let mut prev = -1;
                for ram in rams {
                    let sc = static_score(&phone(api, ram, cores, 2_000_000)).score;
                    assert!(sc >= prev, "api {} cores {} ram {}: {} < {}", api, cores, ram, sc, prev);
                    prev = sc;
                }
            }
        }
    }

    #[test]
    fn pressure_never_raises_anything() {
        let base = phone(34, 8000, 8, 3_000_000);
        let d0 = run(&base);
        let variants: Vec<Signals> = vec![
            { let mut s = base.clone(); s.thermal = 2; s },
            { let mut s = base.clone(); s.thermal = 4; s },
            { let mut s = base.clone(); s.power_save = true; s },
            { let mut s = base.clone(); s.battery_pct = 8; s },
            { let mut s = base.clone(); s.mem_pressure = 2; s },
            { let mut s = base.clone(); s.ram_avail_mb = 150; s },
        ];
        for v in variants {
            let d = run(&v);
            assert!(d.eff_tier <= d0.eff_tier);
            assert!(d.quality <= d0.quality);
            assert!(d.target_fps <= d0.target_fps);
            assert!(d.image_cache_mb <= d0.image_cache_mb);
            assert!(d.demux_mb <= d0.demux_mb);
            assert!(d.anim_scale_pct <= d0.anim_scale_pct);
            assert_eq!(d.tier, d0.tier, "static tier must not change with live pressure");
        }
    }

    #[test]
    fn heat_lowers_quality_in_steps() {
        let base = phone(34, 8000, 8, 3_000_000);
        let t0 = run(&base).eff_tier;
        let mut hot = base.clone();
        hot.thermal = 2;
        let mut very = base.clone();
        very.thermal = 3;
        assert_eq!(run(&hot).eff_tier, t0 - 1);
        assert_eq!(run(&very).eff_tier, t0 - 2);
        assert!(run(&very).fast_decode);
    }

    #[test]
    fn old_android_without_thermal_api_uses_battery_temperature() {
        let mut s = phone(24, 3000, 8, 2_000_000);
        s.temp_c10 = 460;
        let cool = phone(24, 3000, 8, 2_000_000);
        assert!(run(&s).eff_tier < run(&cool).eff_tier);
        // on a new Android the official status is used, battery temperature alone is ignored
        let mut new = phone(34, 3000, 8, 2_000_000);
        new.temp_c10 = 460;
        assert_eq!(run(&new).eff_tier, run(&phone(34, 3000, 8, 2_000_000)).eff_tier);
    }

    #[test]
    fn memory_limits_follow_free_ram() {
        let mut s = phone(34, 12000, 8, 3_500_000);
        s.ram_avail_mb = 400;
        let d = run(&s);
        assert!(d.image_cache_mb <= 400 / 6);
        assert!(d.demux_mb <= 100);
        let mut tight = s.clone();
        tight.ram_avail_mb = 200;
        let d2 = run(&tight);
        assert_eq!(d2.demux_mb, 16);
        assert_eq!(d2.readahead_s, 8);
    }

    #[test]
    fn decode_threads_never_exceed_cores() {
        for cores in 1..=12 {
            for ram in [1024, 3000, 6000, 12000] {
                let d = run(&phone(34, ram, cores, 2_500_000));
                if d.decode_threads > 0 {
                    assert!(d.decode_threads <= (cores - 1).max(1), "cores {} threads {}", cores, d.decode_threads);
                }
            }
        }
    }

    #[test]
    fn governor_lowers_quality_on_a_phone_that_stutters() {
        let mut gov = Governor::default();
        let mut s = phone(34, 8000, 8, 3_000_000);
        s.frames_valid = true;
        s.frame_p95_ms10 = 450;
        s.frame_drop_pct = 25;
        let before = decide(&mut gov, &s).eff_tier;
        let mut last = before;
        for i in 1..=6 {
            s.now_ms = 10_000 * i;
            s.frame_seq = i;
            last = decide(&mut gov, &s).eff_tier;
        }
        assert!(last < before);
        // and it never goes below nano
        assert!(last <= 4);
        // comfortable again for a long time: it comes back
        s.frame_p95_ms10 = 120;
        s.frame_drop_pct = 0;
        for i in 7..=40 {
            s.now_ms = 10_000 * i;
            s.frame_seq = i;
            last = decide(&mut gov, &s).eff_tier;
        }
        assert_eq!(last, before);
    }

    #[test]
    fn emulator_is_measured_not_guessed() {
        let mut s = phone(30, 2048, 4, 0);
        s.hardware = "ranchu".into();
        let d = run(&s);
        assert!(d.reasons.contains(&"emulator"));
        assert_eq!(d.matched_id, "emu");
    }

    #[test]
    fn weak_gpu_caps_effects() {
        let mut s = phone(30, 6000, 8, 2_400_000);
        s.platform = "mt6761".into(); // weak GPU flag
        s.bench = 80; // even a strong measured score
        let d = run(&s);
        assert!(d.effects <= 1);
    }

    #[test]
    fn output_text_has_all_keys() {
        let d = run(&phone(34, 6000, 8, 2_400_000));
        let t = d.to_text();
        for k in [
            "tier=", "tier_name=", "eff_tier=", "score=", "confidence=", "quality=", "target_fps=", "frame_pacing_fps=",
            "anim_scale_pct=", "effects=", "image_cache_mb=", "thumb_px=", "list_prefetch=", "decode_threads=",
            "demux_mb=", "readahead_s=", "audio_buffer_s=", "vlc_caching_ms=", "fast_decode=", "prefer_light_engine=",
            "visualizer_fps=", "bg_workers=", "reasons=", "governor_level=", "matched=",
        ] {
            assert!(t.contains(k), "missing {}", k);
        }
    }

    #[test]
    fn fuzz_never_panics_and_stays_in_range() {
        // simple deterministic pseudo random generator, no crates needed
        let mut x: u64 = 0x9E3779B97F4A7C15;
        let mut next = || {
            x ^= x << 13;
            x ^= x >> 7;
            x ^= x << 17;
            x
        };
        let mut gov = Governor::default();
        for i in 0..20_000 {
            let s = Signals {
                api: (next() % 80) as i32,
                ram_total_mb: (next() % 40_000) as i32,
                ram_avail_mb: (next() % 20_000) as i32,
                cores: (next() % 40) as i32,
                cpu_max_khz: (next() % 6_000_000) as i32,
                refresh_hz: (next() % 300) as i32,
                battery_pct: (next() % 120) as i32 - 10,
                thermal: (next() % 9) as i32,
                temp_c10: (next() % 700) as i32 - 50,
                mem_pressure: (next() % 4) as i32,
                bench: (next() % 130) as i32 - 10,
                power_save: next() % 2 == 0,
                low_ram: next() % 5 == 0,
                frames_valid: next() % 2 == 0,
                frame_p95_ms10: (next() % 2000) as i32,
                frame_drop_pct: (next() % 120) as i32,
                frame_seq: i,
                now_ms: i * 3000,
                ..Default::default()
            };
            let d = decide(&mut gov, &s);
            assert!(d.tier <= 4 && d.eff_tier <= d.tier);
            assert!((0..=100).contains(&d.score));
            assert!((0..=100).contains(&d.quality));
            assert!(d.target_fps >= 24 && d.target_fps <= 120);
            assert!(d.image_cache_mb >= 4);
            assert!(d.demux_mb >= 16 && d.demux_mb <= 128);
            assert!(d.decode_threads >= 0);
            assert!(d.anim_scale_pct >= 40 && d.anim_scale_pct <= 100);
        }
    }
}
