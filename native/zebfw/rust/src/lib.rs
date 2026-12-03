//! ZEB Firewall - Rust part: decides if ONE web address may be opened.
//!
//! Plain rules, no network, no files, no memory kept between calls (so it is safe from any thread).
//! The same rules also exist in Dart (lib/core/security/zeb_firewall.dart) as a fallback when this
//! library is not inside the app; a shared test list keeps both in step.
//!
//! Verdict codes (0 = allowed): see [`Verdict`].

use std::ffi::{c_char, CStr};
use std::net::{Ipv4Addr, Ipv6Addr};

pub const ABI_VERSION: i32 = 1;
pub const MAX_URL_LEN: usize = 2048;

#[repr(i32)]
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Verdict {
    Allowed = 0,
    BadLength = 1,
    BadCharacters = 2,
    BadScheme = 3,
    UserInfo = 4,
    NoHost = 5,
    BadPort = 6,
    Loopback = 7,
    LinkLocal = 8,
    PrivateLan = 9,
    DangerousPort = 10,
    DisguisedIp = 12,
    ReservedIp = 13,
}

const ALLOWED_SCHEMES: [&str; 12] = [
    "http", "https", "ws", "wss", "rtsp", "rtsps", "rtmp", "rtmps", "rtp", "udp", "srt", "mms",
];

/// Ports that are used by mail, file sharing, remote login and similar services. A media player
/// never needs them. (554 for RTSP and 1935 for RTMP are NOT in this list on purpose.)
const DANGEROUS_PORTS: [u16; 62] = [
    1, 7, 9, 11, 13, 15, 17, 19, 20, 21, 22, 23, 25, 37, 42, 43, 53, 69, 77, 79, 87, 95, 101, 102,
    103, 104, 109, 110, 111, 113, 115, 117, 119, 123, 135, 137, 139, 143, 161, 179, 389, 427, 445,
    465, 512, 513, 514, 515, 526, 530, 531, 532, 540, 548, 556, 563, 587, 601, 636, 993, 995, 3389,
];

fn is_dangerous_port(p: u16) -> bool {
    DANGEROUS_PORTS.contains(&p) || (6665..=6669).contains(&p) || p == 5060 || p == 5061
}

fn classify_v4(ip: Ipv4Addr, allow_lan: bool) -> Verdict {
    let o = ip.octets();
    if ip.is_loopback() || o[0] == 0 {
        return Verdict::Loopback;
    }
    if ip.is_link_local() {
        // Includes 169.254.169.254, the cloud "metadata" address: never allowed.
        return Verdict::LinkLocal;
    }
    if ip.is_multicast() || ip.is_broadcast() || o[0] >= 240 {
        return Verdict::ReservedIp;
    }
    let cgnat = o[0] == 100 && (64..=127).contains(&o[1]);
    if ip.is_private() || cgnat {
        return if allow_lan { Verdict::Allowed } else { Verdict::PrivateLan };
    }
    Verdict::Allowed
}

fn classify_v6(ip: Ipv6Addr, allow_lan: bool) -> Verdict {
    if let Some(v4) = ip.to_ipv4_mapped() {
        return classify_v4(v4, allow_lan);
    }
    if ip.is_loopback() || ip.is_unspecified() {
        return Verdict::Loopback;
    }
    let seg = ip.segments();
    if (seg[0] & 0xffc0) == 0xfe80 {
        return Verdict::LinkLocal;
    }
    if ip.is_multicast() {
        return Verdict::ReservedIp;
    }
    if (seg[0] & 0xfe00) == 0xfc00 {
        return if allow_lan { Verdict::Allowed } else { Verdict::PrivateLan };
    }
    Verdict::Allowed
}

/// True for forms like `2130706433`, `0x7f.1` or `127.1` that some resolvers read as an IP address
/// but that are not a normal dotted address. They are the classic way to sneak past a filter.
fn looks_like_disguised_ip(host: &str) -> bool {
    if host.is_empty() {
        return false;
    }
    let labels: Vec<&str> = host.split('.').collect();
    if labels.iter().any(|l| l.len() > 2 && (l.starts_with("0x") || l.starts_with("0X"))) {
        return true;
    }
    let numeric = |l: &&str| !l.is_empty() && l.bytes().all(|b| b.is_ascii_digit());
    if labels.iter().all(numeric) {
        // all-number hosts: only a normal 4-part address without leading zeros is honest
        return labels.len() != 4 || labels.iter().any(|l| l.len() > 1 && l.starts_with('0'));
    }
    false
}

/// Checks one web address. `allow_lan` = true lets home-network addresses through (needed for
/// casting to a TV); the dangerous ones (loopback, link-local/metadata, reserved) stay blocked.
pub fn check_url(url: &str, allow_lan: bool) -> Verdict {
    if url.is_empty() || url.len() > MAX_URL_LEN {
        return Verdict::BadLength;
    }
    if url.bytes().any(|b| b <= 0x20 || b == 0x7f || b == b'\\') {
        return Verdict::BadCharacters;
    }
    let sep = match url.find("://") {
        Some(i) => i,
        None => return Verdict::BadScheme,
    };
    let scheme = url[..sep].to_ascii_lowercase();
    if !ALLOWED_SCHEMES.contains(&scheme.as_str()) {
        return Verdict::BadScheme;
    }
    let rest = &url[sep + 3..];
    let end = rest.find(|c| c == '/' || c == '?' || c == '#').unwrap_or(rest.len());
    let authority = &rest[..end];
    if authority.contains('@') {
        return Verdict::UserInfo;
    }

    let (host_raw, port_raw): (&str, Option<&str>) = if let Some(stripped) = authority.strip_prefix('[') {
        match stripped.find(']') {
            None => return Verdict::NoHost,
            Some(close) => {
                let after = &stripped[close + 1..];
                let port = if after.is_empty() {
                    None
                } else if let Some(p) = after.strip_prefix(':') {
                    Some(p)
                } else {
                    return Verdict::BadPort;
                };
                (&stripped[..close], port)
            }
        }
    } else {
        match authority.rfind(':') {
            Some(i) => (&authority[..i], Some(&authority[i + 1..])),
            None => (authority, None),
        }
    };

    if let Some(p) = port_raw {
        if p.is_empty() || p.len() > 5 || !p.bytes().all(|b| b.is_ascii_digit()) {
            return Verdict::BadPort;
        }
        match p.parse::<u32>() {
            Ok(n) if (1..=65535).contains(&n) => {
                if is_dangerous_port(n as u16) {
                    return Verdict::DangerousPort;
                }
            }
            _ => return Verdict::BadPort,
        }
    }

    let host = host_raw.trim_end_matches('.').to_ascii_lowercase();
    if host.is_empty() {
        return Verdict::NoHost;
    }
    if host == "localhost" || host.ends_with(".localhost") {
        return Verdict::Loopback;
    }
    if let Ok(v6) = host.parse::<Ipv6Addr>() {
        return classify_v6(v6, allow_lan);
    }
    if let Ok(v4) = host.parse::<Ipv4Addr>() {
        return classify_v4(v4, allow_lan);
    }
    if looks_like_disguised_ip(&host) {
        return Verdict::DisguisedIp;
    }
    if host.contains(':') {
        return Verdict::NoHost;
    }
    Verdict::Allowed
}

// ---------------------------------------------------------------------------------------------
// C ABI (what Dart calls through dart:ffi). Never panics: panic = "abort" in release, and no
// code above can index out of range or unwrap an error.
// ---------------------------------------------------------------------------------------------

#[no_mangle]
pub extern "C" fn zebfw_rs_abi_version() -> i32 {
    ABI_VERSION
}

/// # Safety
/// `url` must be null or point to a NUL-terminated string that stays valid for the call.
#[no_mangle]
pub unsafe extern "C" fn zebfw_rs_check_url(url: *const c_char, allow_lan: i32) -> i32 {
    if url.is_null() {
        return Verdict::BadLength as i32;
    }
    let s = match CStr::from_ptr(url).to_str() {
        Ok(s) => s,
        Err(_) => return Verdict::BadCharacters as i32,
    };
    check_url(s, allow_lan != 0) as i32
}

#[cfg(test)]
mod tests {
    use super::*;

    fn ok(u: &str) {
        assert_eq!(check_url(u, false), Verdict::Allowed, "{u}");
    }
    fn bad(u: &str, v: Verdict) {
        assert_eq!(check_url(u, false), v, "{u}");
    }

    #[test]
    fn normal_media_links_pass() {
        ok("https://example.com/video.mp4");
        ok("http://radio.example.org:8000/live");
        ok("https://cdn.example.com/a/b.m3u8?token=1#x");
        ok("rtsp://camera.example.com:554/stream");
        ok("rtmp://live.example.com:1935/app/key");
        ok("https://[2606:4700::1111]/x");
        ok("HTTPS://Example.COM/path");
    }

    #[test]
    fn dangerous_schemes_blocked() {
        for u in ["file:///etc/passwd", "javascript:alert(1)", "intent://x#Intent;end", "content://a/b", "ftp://a.com/x"] {
            bad(u, Verdict::BadScheme);
        }
        bad("example.com/x", Verdict::BadScheme);
    }

    #[test]
    fn tricks_blocked() {
        bad("https://good.com@evil.com/x", Verdict::UserInfo);
        bad("https://a.com/x y", Verdict::BadCharacters);
        bad("https://a.com\\@b.com/", Verdict::BadCharacters);
        bad("https://", Verdict::NoHost);
        bad("https://a.com:99999/", Verdict::BadPort);
        bad("https://a.com:/", Verdict::BadPort);
        bad("https://a.com:22/", Verdict::DangerousPort);
        bad("https://a.com:445/", Verdict::DangerousPort);
    }

    #[test]
    fn local_and_metadata_addresses_blocked() {
        bad("http://localhost/x", Verdict::Loopback);
        bad("http://app.localhost/x", Verdict::Loopback);
        bad("http://127.0.0.1:8080/", Verdict::Loopback);
        bad("http://0.0.0.0/", Verdict::Loopback);
        bad("http://[::1]/", Verdict::Loopback);
        bad("http://169.254.169.254/latest/meta-data", Verdict::LinkLocal);
        bad("http://[fe80::1]/", Verdict::LinkLocal);
        bad("http://[::ffff:127.0.0.1]/", Verdict::Loopback);
        bad("http://224.0.0.1/", Verdict::ReservedIp);
    }

    #[test]
    fn disguised_ips_blocked() {
        bad("http://2130706433/", Verdict::DisguisedIp);
        bad("http://0x7f.0.0.1/", Verdict::DisguisedIp);
        bad("http://127.1/", Verdict::DisguisedIp);
        bad("http://010.0.0.1/", Verdict::DisguisedIp);
        // names with a number label are normal and must pass
        ok("https://01.cdn.example.com/x");
        // a hex-looking real name must still pass
        ok("https://add.bad.example/");
    }

    #[test]
    fn lan_only_when_allowed() {
        for u in ["http://192.168.1.20:8008/", "http://10.0.0.5/", "http://172.16.4.4/", "http://100.64.1.1/", "http://[fd00::5]/"] {
            assert_eq!(check_url(u, false), Verdict::PrivateLan, "{u}");
            assert_eq!(check_url(u, true), Verdict::Allowed, "{u}");
        }
        // even with LAN allowed these stay blocked
        assert_eq!(check_url("http://127.0.0.1/", true), Verdict::Loopback);
        assert_eq!(check_url("http://169.254.169.254/", true), Verdict::LinkLocal);
    }

    #[test]
    fn length_limits() {
        bad("", Verdict::BadLength);
        let long = format!("https://a.com/{}", "x".repeat(MAX_URL_LEN));
        bad(&long, Verdict::BadLength);
    }

    #[test]
    fn c_abi_works() {
        use std::ffi::CString;
        let good = CString::new("https://example.com/a.mp4").unwrap();
        let evil = CString::new("http://169.254.169.254/").unwrap();
        unsafe {
            assert_eq!(zebfw_rs_check_url(good.as_ptr(), 0), 0);
            assert_eq!(zebfw_rs_check_url(evil.as_ptr(), 1), Verdict::LinkLocal as i32);
            assert_eq!(zebfw_rs_check_url(std::ptr::null(), 0), Verdict::BadLength as i32);
        }
        assert_eq!(zebfw_rs_abi_version(), ABI_VERSION);
    }
}
