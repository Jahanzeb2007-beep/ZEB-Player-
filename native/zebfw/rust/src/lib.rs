//! ZEB Firewall - Rust part: decides if ONE web address may be opened.
//!
//! Plain rules, no network, no files, no memory kept between calls (so it is safe from any thread).
//! The same rules also exist in Dart (lib/core/security/zeb_firewall.dart) as a fallback when this
//! library is not inside the app; a shared test list keeps both in step.
//!
//! Verdict codes (0 = allowed): see [`Verdict`].

use std::ffi::{c_char, CStr};
use std::net::{Ipv4Addr, Ipv6Addr};

pub const ABI_VERSION: i32 = 2;
/// Signed CDN / token links are often longer than 2048 characters, so V6 allows up to 8192.
pub const MAX_URL_LEN: usize = 8192;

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
    BadHost = 14,
}

const ALLOWED_SCHEMES: &[&str] = &[
    "http", "https", "ws", "wss", "rtsp", "rtsps", "rtsph", "rtspt", "rtspu", "rtmp", "rtmps", "rtmpe",
    "rtmpt", "rtmpte", "rtp", "udp", "srt", "mms", "mmsh", "mmst",
];

/// Ports that are used by mail, file sharing, remote login and similar services. A media player
/// never needs them. (554 for RTSP and 1935 for RTMP are NOT in this list on purpose.)
const DANGEROUS_PORTS: &[u16] = &[
    1, 7, 9, 11, 13, 15, 17, 19, 20, 21, 22, 23, 25, 37, 42, 43, 53, 69, 77, 79, 87, 95, 101, 102,
    103, 104, 109, 110, 111, 113, 115, 117, 119, 123, 135, 137, 139, 143, 161, 179, 389, 427, 445,
    465, 512, 513, 514, 515, 526, 530, 531, 532, 540, 548, 556, 563, 587, 601, 636, 993, 995, 3389,
    // V6: databases, remote desktop and container/admin ports. No media server ever uses these.
    873, 1433, 1521, 2049, 2375, 2376, 3306, 5432, 5900, 6379, 9200, 11211, 27017,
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

fn v4_from_segments(hi: u16, lo: u16) -> Ipv4Addr {
    Ipv4Addr::new((hi >> 8) as u8, (hi & 0xff) as u8, (lo >> 8) as u8, (lo & 0xff) as u8)
}

fn classify_v6(ip: Ipv6Addr, allow_lan: bool) -> Verdict {
    if let Some(v4) = ip.to_ipv4_mapped() {
        return classify_v4(v4, allow_lan);
    }
    if ip.is_loopback() || ip.is_unspecified() {
        return Verdict::Loopback;
    }
    let seg = ip.segments();
    // V6: an IPv4 address hidden inside an IPv6 one (NAT64, 6to4, IPv4-compatible) is judged as
    // the IPv4 address it really is.
    if seg[0] == 0x0064 && seg[1] == 0xff9b && seg[2..6].iter().all(|s| *s == 0) {
        return classify_v4(v4_from_segments(seg[6], seg[7]), allow_lan);
    }
    if seg[0] == 0x2002 {
        return classify_v4(v4_from_segments(seg[1], seg[2]), allow_lan);
    }
    if seg[0..6].iter().all(|s| *s == 0) {
        return classify_v4(v4_from_segments(seg[6], seg[7]), allow_lan);
    }
    if (seg[0] & 0xffc0) == 0xfe80 {
        return Verdict::LinkLocal;
    }
    if ip.is_multicast() {
        return Verdict::ReservedIp;
    }
    if (seg[0] & 0xfe00) == 0xfc00 || (seg[0] & 0xffc0) == 0xfec0 {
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

/// A `name@host` part is only refused when it is shaped like a fake host (`good.com@evil.com`,
/// `good.com:443@evil.com`). Normal logins such as `admin:pass@camera` (IP cameras, IPTV panels)
/// pass, because the REAL host (after the last `@`) is still checked in full.
fn deceptive_userinfo(u: &str) -> bool {
    if u.contains('@') {
        return true;
    }
    let (user, pass) = match u.find(':') {
        Some(i) => (&u[..i], Some(&u[i + 1..])),
        None => (u, None),
    };
    if !user.contains('.') {
        return false;
    }
    match pass {
        None => true,
        Some(p) => !p.is_empty() && p.len() <= 5 && p.bytes().all(|b| b.is_ascii_digit()),
    }
}

fn is_loopback_alias(host: &str) -> bool {
    const NAMES: &[&str] = &["localhost", "ip6-localhost", "ip6-loopback"];
    const SUFFIXES: &[&str] = &[".localhost", ".localtest.me", ".lvh.me", ".vcap.me"];
    const BARE: &[&str] = &["localtest.me", "lvh.me", "vcap.me"];
    NAMES.contains(&host) || BARE.contains(&host) || SUFFIXES.iter().any(|s| host.ends_with(s))
}

fn octet(l: &str) -> Option<u8> {
    if l.is_empty() || l.len() > 3 || !l.bytes().all(|b| b.is_ascii_digit()) {
        return None;
    }
    if l.len() > 1 && l.starts_with('0') {
        return None;
    }
    l.parse::<u8>().ok()
}

/// Wildcard-DNS names such as `127.0.0.1.nip.io` or `10-0-0-5.sslip.io` simply point at the IP
/// written inside them. Returns that IP, if there is one.
fn wildcard_dns_ip(host: &str) -> Option<Ipv4Addr> {
    const SUFFIXES: &[&str] = &[".nip.io", ".sslip.io", ".xip.io"];
    let name = SUFFIXES.iter().find_map(|s| host.strip_suffix(s))?;
    let labels: Vec<&str> = name.split('.').collect();
    if labels.len() >= 4 {
        let t = &labels[labels.len() - 4..];
        if let (Some(a), Some(b), Some(c), Some(d)) = (octet(t[0]), octet(t[1]), octet(t[2]), octet(t[3])) {
            return Some(Ipv4Addr::new(a, b, c, d));
        }
    }
    let last = labels.last()?;
    let parts: Vec<&str> = last.split('-').collect();
    if parts.len() >= 4 {
        let t = &parts[parts.len() - 4..];
        if let (Some(a), Some(b), Some(c), Some(d)) = (octet(t[0]), octet(t[1]), octet(t[2]), octet(t[3])) {
            return Some(Ipv4Addr::new(a, b, c, d));
        }
    }
    None
}

/// Checks one web address. `allow_lan` = true lets home-network addresses through (needed for
/// casting to a TV); the dangerous ones (loopback, link-local/metadata, reserved) stay blocked.
pub fn check_url(url: &str, allow_lan: bool) -> Verdict {
    if url.is_empty() || url.len() > MAX_URL_LEN {
        return Verdict::BadLength;
    }
    // V6: spaces inside a path or query are normal in playlists and are allowed there.
    // Control characters are never allowed.
    if url.bytes().any(|b| b < 0x20 || b == 0x7f) {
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
    let authority_full = &rest[..end];
    // A space or backslash in the host part is a parsing trick, never a real address.
    if authority_full.bytes().any(|b| b == b' ' || b == b'\\') {
        return Verdict::BadCharacters;
    }
    let authority = match authority_full.rfind('@') {
        Some(at) => {
            if deceptive_userinfo(&authority_full[..at]) {
                return Verdict::UserInfo;
            }
            &authority_full[at + 1..]
        }
        None => authority_full,
    };

    let (host_raw, port_raw, bracketed): (&str, Option<&str>, bool) =
        if let Some(stripped) = authority.strip_prefix('[') {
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
                    (&stripped[..close], port, true)
                }
            }
        } else {
            match authority.rfind(':') {
                Some(i) => (&authority[..i], Some(&authority[i + 1..]), false),
                None => (authority, None, false),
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
    if bracketed {
        return match host.parse::<Ipv6Addr>() {
            Ok(v6) => classify_v6(v6, allow_lan),
            Err(_) => Verdict::NoHost,
        };
    }
    // Real host names only contain letters, digits, '-', '_' and '.'. Anything else in ASCII
    // (for example %2e, '*', ':') is a way to confuse a filter. Non-ASCII (international names) is fine.
    if host
        .bytes()
        .any(|b| b.is_ascii() && !(b.is_ascii_alphanumeric() || b == b'-' || b == b'.' || b == b'_'))
    {
        return Verdict::BadHost;
    }
    if is_loopback_alias(&host) {
        return Verdict::Loopback;
    }
    if let Ok(v4) = host.parse::<Ipv4Addr>() {
        return classify_v4(v4, allow_lan);
    }
    if let Some(v4) = wildcard_dns_ip(&host) {
        let v = classify_v4(v4, allow_lan);
        if v != Verdict::Allowed {
            return v;
        }
    }
    if looks_like_disguised_ip(&host) {
        return Verdict::DisguisedIp;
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
        bad("https://a.com/x\ty", Verdict::BadCharacters);
        bad("https://a.com x/y", Verdict::BadCharacters);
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
    fn v6_normal_links_that_used_to_break_now_pass() {
        ok("https://example.com/my video.mp4");
        ok("https://example.com/a b?x=1 2");
        ok("rtsp://admin:pass@cam.example.com/stream");
        ok("http://user:p%40ss@example.com/live");
        ok("rtmpe://live.example.com/app/key");
        ok("mmsh://radio.example.com/live");
        ok(&format!("https://cdn.example.com/a.m3u8?token={}", "t".repeat(3000)));
        assert_eq!(check_url("rtsp://admin:12345@192.168.1.10:554/s", false), Verdict::PrivateLan);
        assert_eq!(check_url("rtsp://admin:12345@192.168.1.10:554/s", true), Verdict::Allowed);
        // the real host after '@' is still checked
        bad("http://user:pw@127.0.0.1/", Verdict::Loopback);
    }

    #[test]
    fn v6_fake_host_tricks_still_blocked() {
        bad("https://good.com@evil.com/x", Verdict::UserInfo);
        bad("https://good.com:443@evil.com/x", Verdict::UserInfo);
        bad("https://a@b@evil.com/", Verdict::UserInfo);
        bad("http://127%2e0%2e0%2e1/", Verdict::BadHost);
        bad("http://*.example.com/", Verdict::BadHost);
        bad("http://a:b:c/", Verdict::BadPort);
        bad("http://::1/", Verdict::DangerousPort);
    }

    #[test]
    fn v6_hidden_ip_forms() {
        bad("http://[64:ff9b::7f00:1]/", Verdict::Loopback);
        bad("http://[64:ff9b::a9fe:a9fe]/", Verdict::LinkLocal);
        bad("http://[2002:7f00:1::]/", Verdict::Loopback);
        bad("http://[::7f00:1]/", Verdict::Loopback);
        bad("http://[fec0::1]/", Verdict::PrivateLan);
        bad("http://[127.0.0.1]/", Verdict::NoHost);
        ok("http://[64:ff9b::808:808]/");
        ok("http://[2002:808:808::]/");
        bad("http://localtest.me/", Verdict::Loopback);
        bad("http://app.lvh.me/", Verdict::Loopback);
        bad("http://127.0.0.1.nip.io/", Verdict::Loopback);
        bad("http://169-254-169-254.sslip.io/", Verdict::LinkLocal);
        bad("http://10.0.0.5.nip.io/", Verdict::PrivateLan);
        assert_eq!(check_url("http://10-0-0-5.sslip.io/", true), Verdict::Allowed);
        ok("https://8.8.8.8.nip.io/");
        ok("https://plex.example.com/");
    }

    #[test]
    fn v6_new_dangerous_ports() {
        for p in [3306, 5432, 6379, 11211, 27017, 5900, 2375] {
            bad(&format!("https://a.com:{p}/"), Verdict::DangerousPort);
        }
        ok("http://iptv.example.com:8080/live");
        ok("http://iptv.example.com:25461/live");
        ok("http://radio.example.com:8000/");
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
