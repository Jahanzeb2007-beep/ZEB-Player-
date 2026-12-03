//! C ABI of libzeb_brain.so. Called from the C++ shim (zeb_adaptive.so), never directly from Java.
//! Rules: never panic across the boundary, never write past the buffer, always return a code.
//!
//! return value >= 0 : number of bytes written
//!               -1  : bad pointer / bad argument
//!               -2  : output buffer too small
//!               -3  : internal error (caught panic)

use crate::governor::Governor;
use crate::policy::{self, BRAIN_VERSION};
use crate::signals::Signals;
use crate::socdb;
use std::os::raw::c_char;
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::sync::{Mutex, OnceLock};

static GOV: OnceLock<Mutex<Governor>> = OnceLock::new();

fn gov() -> &'static Mutex<Governor> {
    GOV.get_or_init(|| Mutex::new(Governor::default()))
}

fn write_out(text: &str, out: *mut u8, cap: usize) -> i32 {
    let bytes = text.as_bytes();
    if bytes.len() + 1 > cap {
        return -2;
    }
    // SAFETY: caller guarantees `out` is valid for `cap` bytes; checked above that we fit (+ NUL).
    unsafe {
        std::ptr::copy_nonoverlapping(bytes.as_ptr(), out, bytes.len());
        *out.add(bytes.len()) = 0;
    }
    bytes.len() as i32
}

/// NUL-terminated static version string.
#[no_mangle]
pub extern "C" fn zeb_brain_version() -> *const c_char {
    static V: &[u8] = b"1.0.0\0";
    V.as_ptr() as *const c_char
}

/// Turns a `key=value` signal text into a `key=value` decision text.
///
/// # Safety
/// `input` must be valid for `in_len` bytes and `out` valid for `out_cap` bytes.
#[no_mangle]
pub unsafe extern "C" fn zeb_brain_decide(input: *const u8, in_len: usize, out: *mut u8, out_cap: usize) -> i32 {
    if input.is_null() || out.is_null() || out_cap == 0 || in_len > 64 * 1024 {
        return -1;
    }
    // SAFETY: the caller promises `input` is valid for `in_len` bytes (checked non-null above).
    let bytes = unsafe { std::slice::from_raw_parts(input, in_len) };
    let result = catch_unwind(AssertUnwindSafe(|| {
        let text = String::from_utf8_lossy(bytes);
        let signals = Signals::from_text(&text);
        let mut g = gov().lock().unwrap_or_else(|e| e.into_inner());
        policy::decide(&mut g, &signals).to_text()
    }));
    match result {
        Ok(text) => write_out(&text, out, out_cap),
        Err(_) => -3,
    }
}

/// Forget the governor history (call after a re-probe, an Android update or a hardware change).
#[no_mangle]
pub extern "C" fn zeb_brain_reset() {
    let _ = catch_unwind(AssertUnwindSafe(|| {
        let mut g = gov().lock().unwrap_or_else(|e| e.into_inner());
        g.reset();
    }));
}

/// Database facts, for logs and for the CI check.
///
/// # Safety
/// `out` must be valid for `out_cap` bytes.
#[no_mangle]
pub unsafe extern "C" fn zeb_brain_db_info(out: *mut u8, out_cap: usize) -> i32 {
    if out.is_null() || out_cap == 0 {
        return -1;
    }
    let r = catch_unwind(AssertUnwindSafe(|| {
        let d = socdb::db();
        format!("brain={}\nsoc_entries={}\nbrand_entries={}\ndb_errors={}\n", BRAIN_VERSION, d.socs.len(), d.brands.len(), d.errors.len())
    }));
    match r {
        Ok(t) => write_out(&t, out, out_cap),
        Err(_) => -3,
    }
}

/// Built-in self test. Returns the number of failed checks (0 = all good) and a short report.
///
/// # Safety
/// `out` must be valid for `out_cap` bytes (it may be null if `out_cap` is 0).
#[no_mangle]
pub unsafe extern "C" fn zeb_brain_selftest(out: *mut u8, out_cap: usize) -> i32 {
    let r = catch_unwind(AssertUnwindSafe(|| selftest_report()));
    match r {
        Ok((fails, report)) => {
            if !out.is_null() && out_cap > 0 {
                let _ = write_out(&report, out, out_cap);
            }
            fails
        }
        Err(_) => -3,
    }
}

fn mk(api: i32, ram: i32, cores: i32, khz: i32) -> Signals {
    let mut s = Signals::default();
    s.api = api;
    s.ram_total_mb = ram;
    s.cores = cores;
    s.cpu_max_khz = khz;
    s.abis = "arm64-v8a,armeabi-v7a".into();
    s.battery_pct = 80;
    s.refresh_hz = 60;
    s
}

pub fn selftest_report() -> (i32, String) {
    let mut fails = 0;
    let mut rep = String::new();
    let mut check = |name: &str, ok: bool| {
        if !ok {
            fails += 1;
        }
        rep.push_str(&format!("{}:{}\n", name, if ok { "ok" } else { "FAIL" }));
    };

    let d = socdb::db();
    check("db_parsed", d.errors.is_empty() && d.socs.len() >= 120);

    let mut g = Governor::default();
    let nano = policy::decide(&mut g, &{
        let mut s = mk(21, 900, 4, 1_200_000);
        s.abis = "armeabi-v7a".into();
        s
    });
    let low = policy::decide(&mut g, &mk(30, 1800, 8, 1_800_000));
    let mid = policy::decide(&mut g, &mk(33, 5500, 8, 2_400_000));
    let flag = policy::decide(&mut g, &mk(36, 11500, 8, 4_200_000));
    check("ladder_order", nano.score < low.score && low.score < mid.score && mid.score < flag.score);
    check("nano_is_light", nano.tier == 0 && nano.effects == 0 && nano.target_fps == 30);
    check("flagship_is_full", flag.tier == 4 && flag.effects == 3);

    let mut hot = mk(34, 8000, 8, 3_000_000);
    let cool = policy::decide(&mut g, &hot);
    hot.thermal = 3;
    let hotd = policy::decide(&mut g, &hot);
    check("heat_lowers_quality", hotd.eff_tier < cool.eff_tier && hotd.quality < cool.quality);

    let future = policy::decide(&mut g, &mk(99, 16000, 10, 4_500_000));
    check("future_android_ok", future.tier >= 3);

    let none = policy::decide(&mut g, &Signals::default());
    check("unknown_device_cautious", none.tier <= 2);

    (fails, rep)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn call(input: &str, cap: usize) -> (i32, String) {
        let mut buf = vec![0u8; cap];
        let n = unsafe { zeb_brain_decide(input.as_ptr(), input.len(), buf.as_mut_ptr(), cap) };
        let text = if n >= 0 { String::from_utf8_lossy(&buf[..n as usize]).to_string() } else { String::new() };
        (n, text)
    }

    #[test]
    fn decide_roundtrip() {
        zeb_brain_reset();
        let (n, t) = call("api=34\nram_total_mb=8000\ncores=8\ncpu_max_khz=3000000\n", 4096);
        assert!(n > 0);
        assert!(t.contains("tier="));
        assert!(t.contains("target_fps="));
    }

    #[test]
    fn small_buffer_is_reported_not_overrun() {
        let (n, _) = call("api=34\n", 16);
        assert_eq!(n, -2);
    }

    #[test]
    fn null_and_empty_are_safe() {
        let mut buf = [0u8; 64];
        unsafe {
            assert_eq!(zeb_brain_decide(std::ptr::null(), 0, buf.as_mut_ptr(), 64), -1);
            assert_eq!(zeb_brain_decide(b"a=1".as_ptr(), 3, std::ptr::null_mut(), 64), -1);
            assert_eq!(zeb_brain_decide(b"a=1".as_ptr(), 3, buf.as_mut_ptr(), 0), -1);
        }
        let (n, t) = call("", 4096);
        assert!(n > 0 && t.contains("tier="));
    }

    #[test]
    fn invalid_utf8_is_survived() {
        let bad: [u8; 6] = [b'a', b'=', 0xFF, 0xFE, b'\n', b'x'];
        let mut buf = vec![0u8; 4096];
        let n = unsafe { zeb_brain_decide(bad.as_ptr(), bad.len(), buf.as_mut_ptr(), buf.len()) };
        assert!(n > 0);
    }

    #[test]
    fn selftest_passes() {
        let (fails, rep) = selftest_report();
        assert_eq!(fails, 0, "{}", rep);
    }

    #[test]
    fn version_and_db_info() {
        let v = unsafe { std::ffi::CStr::from_ptr(zeb_brain_version()) };
        assert_eq!(v.to_str().unwrap(), BRAIN_VERSION);
        let mut buf = [0u8; 256];
        let n = unsafe { zeb_brain_db_info(buf.as_mut_ptr(), 256) };
        assert!(n > 0);
        assert!(String::from_utf8_lossy(&buf[..n as usize]).contains("db_errors=0"));
    }
}
