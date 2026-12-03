//! Tiny `key=value` line format shared by Kotlin, C++ and Rust.
//! Unknown keys are ignored and missing keys use defaults, so an older and a newer
//! part of the system always understand each other.

pub struct Kv<'a> {
    pairs: Vec<(&'a str, &'a str)>,
}

impl<'a> Kv<'a> {
    pub fn parse(text: &'a str) -> Kv<'a> {
        let mut pairs = Vec::new();
        for line in text.lines() {
            let line = line.trim();
            if line.is_empty() || line.starts_with('#') {
                continue;
            }
            if let Some((k, v)) = line.split_once('=') {
                let k = k.trim();
                if !k.is_empty() {
                    pairs.push((k, v.trim()));
                }
            }
        }
        Kv { pairs }
    }

    pub fn get(&self, key: &str) -> Option<&'a str> {
        // last value wins
        self.pairs.iter().rev().find(|(k, _)| *k == key).map(|(_, v)| *v)
    }

    pub fn has(&self, key: &str) -> bool {
        self.get(key).map(|v| !v.is_empty()).unwrap_or(false)
    }

    pub fn int(&self, key: &str, default: i64) -> i64 {
        match self.get(key) {
            Some(v) => parse_int(v).unwrap_or(default),
            None => default,
        }
    }

    pub fn flag(&self, key: &str) -> bool {
        matches!(self.get(key), Some("1") | Some("true") | Some("yes"))
    }

    pub fn text(&self, key: &str) -> String {
        self.get(key).unwrap_or("").chars().take(96).collect()
    }
}

fn parse_int(v: &str) -> Option<i64> {
    let v = v.trim();
    if let Ok(n) = v.parse::<i64>() {
        return Some(n);
    }
    // tolerate "12.5" -> 12
    v.split('.').next().and_then(|p| p.parse::<i64>().ok())
}

pub struct Out {
    buf: String,
}

impl Out {
    pub fn new() -> Out {
        Out { buf: String::with_capacity(768) }
    }
    pub fn put_i(&mut self, k: &str, v: i64) {
        self.buf.push_str(k);
        self.buf.push('=');
        self.buf.push_str(&v.to_string());
        self.buf.push('\n');
    }
    pub fn put_s(&mut self, k: &str, v: &str) {
        self.buf.push_str(k);
        self.buf.push('=');
        for c in v.chars() {
            self.buf.push(if c == '\n' || c == '\r' { ' ' } else { c });
        }
        self.buf.push('\n');
    }
    pub fn put_f(&mut self, k: &str, v: f32) {
        self.buf.push_str(k);
        self.buf.push('=');
        self.buf.push_str(&format!("{:.1}", v));
        self.buf.push('\n');
    }
    pub fn into_string(self) -> String {
        self.buf
    }
}

impl Default for Out {
    fn default() -> Self {
        Out::new()
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn parses_and_defaults() {
        let kv = Kv::parse("a=1\nb = 2.9\n# c\nbad line\nflag=1\nname=Hello World\n");
        assert_eq!(kv.int("a", 0), 1);
        assert_eq!(kv.int("b", 0), 2);
        assert_eq!(kv.int("missing", 7), 7);
        assert!(kv.flag("flag"));
        assert_eq!(kv.text("name"), "Hello World");
    }

    #[test]
    fn last_value_wins_and_garbage_is_safe() {
        let kv = Kv::parse("x=1\nx=2\ny=abc\n=\n\u{0}\n");
        assert_eq!(kv.int("x", 0), 2);
        assert_eq!(kv.int("y", 5), 5);
    }
}
