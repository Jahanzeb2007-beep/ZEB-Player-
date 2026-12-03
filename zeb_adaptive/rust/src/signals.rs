//! Everything the system knows about the phone right now. Every field has a safe default,
//! so a missing or unreadable value never breaks anything (it just counts as "unknown").

use crate::wire::Kv;

#[derive(Clone, Debug)]
pub struct Signals {
    // --- static (change only with hardware / Android update) ---
    pub api: i32,
    pub abi: String,
    pub abis: String, // all supported ABIs, comma separated
    pub ram_total_mb: i32, // 0 = unknown
    pub low_ram: bool,     // Android Go / isLowRamDevice / ro.config.low_ram
    pub cores: i32,        // 0 = unknown
    pub cpu_max_khz: i32,  // highest core max frequency, 0 = unknown
    pub big_cores: i32,    // cores running >= 75% of the highest max frequency
    pub soc_model: String,
    pub soc_vendor: String,
    pub hardware: String,
    pub board: String,
    pub platform: String,
    pub cpu_hw: String, // /proc/cpuinfo "Hardware" line
    pub model: String,
    pub manufacturer: String,
    pub brand: String,
    pub bench: i32, // measured CPU score 0..100, -1 = not measured
    // --- dynamic ---
    pub ram_avail_mb: i32, // 0 = unknown
    pub refresh_hz: i32,   // 0 = unknown
    pub battery_pct: i32,  // -1 = unknown
    pub charging: bool,
    pub power_save: bool,
    pub thermal: i32,  // PowerManager thermal status 0..6 (API 29+), 0 = none/unknown
    pub temp_c10: i32, // temperature in tenths of a degree C, -1 = unknown
    pub mem_pressure: i32, // 0 none, 1 moderate, 2 critical
    // --- frame feedback (runtime governor) ---
    pub frames_valid: bool,
    pub frame_p95_ms10: i32, // 95th percentile frame time, tenths of a millisecond
    pub frame_drop_pct: i32,
    pub frame_seq: i64, // id of the measurement window; the same window is never counted twice
    pub now_ms: i64, // monotonic clock (SystemClock.elapsedRealtime)
}

impl Default for Signals {
    fn default() -> Self {
        Signals {
            api: 0,
            abi: String::new(),
            abis: String::new(),
            ram_total_mb: 0,
            low_ram: false,
            cores: 0,
            cpu_max_khz: 0,
            big_cores: 0,
            soc_model: String::new(),
            soc_vendor: String::new(),
            hardware: String::new(),
            board: String::new(),
            platform: String::new(),
            cpu_hw: String::new(),
            model: String::new(),
            manufacturer: String::new(),
            brand: String::new(),
            bench: -1,
            ram_avail_mb: 0,
            refresh_hz: 0,
            battery_pct: -1,
            charging: false,
            power_save: false,
            thermal: 0,
            temp_c10: -1,
            mem_pressure: 0,
            frames_valid: false,
            frame_p95_ms10: 0,
            frame_drop_pct: 0,
            frame_seq: 0,
            now_ms: 0,
        }
    }
}

fn clamp_i(v: i64, lo: i64, hi: i64) -> i32 {
    v.max(lo).min(hi) as i32
}

impl Signals {
    pub fn from_text(text: &str) -> Signals {
        let kv = Kv::parse(text);
        let d = Signals::default();
        Signals {
            // an unknown future Android version is fine: any value >= 1 is accepted, no upper limit
            api: clamp_i(kv.int("api", d.api as i64), 0, 1000),
            abi: kv.text("abi"),
            abis: kv.text("abis"),
            ram_total_mb: clamp_i(kv.int("ram_total_mb", 0), 0, 1_000_000),
            low_ram: kv.flag("low_ram"),
            cores: clamp_i(kv.int("cores", 0), 0, 256),
            cpu_max_khz: clamp_i(kv.int("cpu_max_khz", 0), 0, 10_000_000),
            big_cores: clamp_i(kv.int("big_cores", 0), 0, 256),
            soc_model: kv.text("soc_model"),
            soc_vendor: kv.text("soc_vendor"),
            hardware: kv.text("hardware"),
            board: kv.text("board"),
            platform: kv.text("platform"),
            cpu_hw: kv.text("cpu_hw"),
            model: kv.text("model"),
            manufacturer: kv.text("manufacturer"),
            brand: kv.text("brand"),
            bench: clamp_i(kv.int("bench", -1), -1, 100),
            ram_avail_mb: clamp_i(kv.int("ram_avail_mb", 0), 0, 1_000_000),
            refresh_hz: clamp_i(kv.int("refresh_hz", 0), 0, 1000),
            battery_pct: clamp_i(kv.int("battery_pct", -1), -1, 100),
            charging: kv.flag("charging"),
            power_save: kv.flag("power_save"),
            thermal: clamp_i(kv.int("thermal", 0), 0, 6),
            temp_c10: clamp_i(kv.int("temp_c10", -1), -1, 2000),
            mem_pressure: clamp_i(kv.int("mem_pressure", 0), 0, 2),
            frames_valid: kv.flag("frames_valid"),
            frame_p95_ms10: clamp_i(kv.int("frame_p95_ms10", 0), 0, 100_000),
            frame_drop_pct: clamp_i(kv.int("frame_drop_pct", 0), 0, 100),
            frame_seq: kv.int("frame_seq", 0).max(0),
            now_ms: kv.int("now_ms", 0).max(0),
        }
    }

    /// True when the phone is 32-bit only (no 64-bit ABI in the list).
    pub fn is_32bit_only(&self) -> bool {
        let list = if self.abis.is_empty() { &self.abi } else { &self.abis };
        if list.is_empty() {
            return false; // unknown: do not punish
        }
        !(list.contains("64"))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn defaults_are_safe() {
        let s = Signals::from_text("");
        assert_eq!(s.api, 0);
        assert_eq!(s.bench, -1);
        assert_eq!(s.battery_pct, -1);
        assert!(!s.is_32bit_only());
    }

    #[test]
    fn future_android_version_is_accepted() {
        let s = Signals::from_text("api=41\n");
        assert_eq!(s.api, 41);
    }

    #[test]
    fn values_are_clamped() {
        let s = Signals::from_text("ram_total_mb=-5\nthermal=99\nbattery_pct=500\nbench=900\n");
        assert_eq!(s.ram_total_mb, 0);
        assert_eq!(s.thermal, 6);
        assert_eq!(s.battery_pct, 100);
        assert_eq!(s.bench, 100);
    }

    #[test]
    fn detects_32bit_only() {
        assert!(Signals::from_text("abis=armeabi-v7a,armeabi\n").is_32bit_only());
        assert!(!Signals::from_text("abis=arm64-v8a,armeabi-v7a\n").is_32bit_only());
        assert!(Signals::from_text("abi=x86\n").is_32bit_only());
        assert!(!Signals::from_text("abi=x86_64\n").is_32bit_only());
    }
}
