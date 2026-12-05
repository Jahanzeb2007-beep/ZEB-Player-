//! Built-in hardware database (data/soc_db.txt, compiled into the library).
//! Pure lookup: no files, no network. A miss is normal and handled by the policy.

use crate::signals::Signals;
use std::sync::OnceLock;

const RAW: &str = include_str!("../data/soc_db.txt");

#[derive(Clone, Debug)]
pub struct Soc {
    pub id: String,
    pub vendor: String,
    pub name: String,
    pub class: u8, // 0..=4
    pub year: i32,
    pub flags: String,
    pub aliases: Vec<String>, // already normalized
}

impl Soc {
    pub fn has_flag(&self, f: char) -> bool {
        self.flags.contains(f)
    }
}

#[derive(Debug)]
pub struct Db {
    pub socs: Vec<Soc>,
    pub brands: Vec<(String, i32)>,
    pub errors: Vec<String>,
}

/// lowercase, letters and digits only ("Snapdragon 8 Gen-2" -> "snapdragon8gen2")
pub fn normalize(s: &str) -> String {
    s.chars()
        .filter(|c| c.is_ascii_alphanumeric())
        .map(|c| c.to_ascii_lowercase())
        .collect()
}

pub fn parse(raw: &str) -> Db {
    let mut socs = Vec::new();
    let mut brands = Vec::new();
    let mut errors = Vec::new();
    for (n, line) in raw.lines().enumerate() {
        let line = line.trim();
        if line.is_empty() || line.starts_with('#') {
            continue;
        }
        let parts: Vec<&str> = line.split('|').collect();
        match parts.first().copied() {
            Some("S") => {
                if parts.len() != 8 {
                    errors.push(format!("line {}: S row needs 8 fields, has {}", n + 1, parts.len()));
                    continue;
                }
                let class = match parts[4].parse::<u8>() {
                    Ok(c) if c <= 4 => c,
                    _ => {
                        errors.push(format!("line {}: bad class '{}'", n + 1, parts[4]));
                        continue;
                    }
                };
                let year = parts[5].parse::<i32>().unwrap_or_else(|_| {
                    errors.push(format!("line {}: bad year '{}'", n + 1, parts[5]));
                    0
                });
                let flags = if parts[6] == "-" { String::new() } else { parts[6].to_string() };
                let aliases: Vec<String> = parts[7]
                    .split(',')
                    .map(normalize)
                    .filter(|a| !a.is_empty())
                    .collect();
                if aliases.is_empty() {
                    errors.push(format!("line {}: no aliases", n + 1));
                    continue;
                }
                socs.push(Soc {
                    id: parts[1].to_string(),
                    vendor: parts[2].to_string(),
                    name: parts[3].to_string(),
                    class,
                    year,
                    flags,
                    aliases,
                });
            }
            Some("B") => {
                if parts.len() != 3 {
                    errors.push(format!("line {}: B row needs 3 fields", n + 1));
                    continue;
                }
                match parts[2].parse::<i32>() {
                    Ok(d) => brands.push((normalize(parts[1]), d)),
                    Err(_) => errors.push(format!("line {}: bad brand delta '{}'", n + 1, parts[2])),
                }
            }
            _ => errors.push(format!("line {}: unknown row type", n + 1)),
        }
    }
    Db { socs, brands, errors }
}

static DB: OnceLock<Db> = OnceLock::new();

pub fn db() -> &'static Db {
    DB.get_or_init(|| parse(RAW))
}

#[derive(Clone, Debug)]
pub struct SocMatch {
    pub soc: Soc,
    /// 100 exact alias, 80 alias is the start of the value, 60 alias is inside the value
    pub strength: i32,
}

fn strength_of(candidate: &str, alias: &str) -> i32 {
    if candidate == alias {
        100
    } else if alias.len() >= 5 && candidate.starts_with(alias) {
        80
    } else if alias.len() >= 6 && candidate.contains(alias) {
        60
    } else {
        0
    }
}

/// Finds the best database entry for this phone, or None.
pub fn find_in(db: &Db, s: &Signals) -> Option<SocMatch> {
    let candidates: [String; 5] = [
        normalize(&s.soc_model),
        normalize(&s.platform),
        normalize(&s.board),
        normalize(&s.hardware),
        normalize(&s.cpu_hw),
    ];
    let mut best: Option<(i32, usize, usize)> = None; // (strength, -candidate_index, soc_index)
    for (si, soc) in db.socs.iter().enumerate() {
        for (ci, cand) in candidates.iter().enumerate() {
            if cand.len() < 2 {
                continue;
            }
            for alias in &soc.aliases {
                let st = strength_of(cand, alias);
                if st == 0 {
                    continue;
                }
                let better = match best {
                    None => true,
                    Some((bs, bci, _)) => st > bs || (st == bs && ci < bci),
                };
                if better {
                    best = Some((st, ci, si));
                }
            }
        }
    }
    best.and_then(|(st, _, si)| db.socs.get(si).map(|soc| SocMatch { soc: soc.clone(), strength: st }))
}

pub fn find(s: &Signals) -> Option<SocMatch> {
    find_in(db(), s)
}

/// Score delta for brands that mostly make entry-level phones (0 when unknown).
pub fn brand_delta(s: &Signals) -> i32 {
    let d = db();
    let names = [normalize(&s.brand), normalize(&s.manufacturer)];
    for n in names.iter() {
        if n.is_empty() {
            continue;
        }
        if let Some((_, delta)) = d.brands.iter().find(|(b, _)| b == n) {
            return *delta;
        }
    }
    0
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn database_has_no_errors() {
        let d = db();
        assert!(d.errors.is_empty(), "database errors: {:?}", d.errors);
        assert!(d.socs.len() >= 120, "only {} entries", d.socs.len());
    }

    #[test]
    fn ids_are_unique() {
        let d = db();
        let mut ids: Vec<&str> = d.socs.iter().map(|s| s.id.as_str()).collect();
        ids.sort();
        let before = ids.len();
        ids.dedup();
        assert_eq!(before, ids.len(), "duplicate ids");
    }

    #[test]
    fn aliases_are_unique_across_entries() {
        use std::collections::HashMap;
        let d = db();
        let mut seen: HashMap<&str, &str> = HashMap::new();
        for s in &d.socs {
            for a in &s.aliases {
                if let Some(prev) = seen.insert(a.as_str(), s.id.as_str()) {
                    panic!("alias '{}' is used by both {} and {}", a, prev, s.id);
                }
            }
        }
    }

    #[test]
    fn normalizes() {
        assert_eq!(normalize("Snapdragon 8 Gen-2"), "snapdragon8gen2");
        assert_eq!(normalize(" MT6765V/CB "), "mt6765vcb");
    }

    fn sig(soc: &str, platform: &str, hw: &str) -> Signals {
        Signals {
            soc_model: soc.into(),
            platform: platform.into(),
            hardware: hw.into(),
            ..Default::default()
        }
    }

    #[test]
    fn famous_chips_are_found_by_every_naming_style() {
        // Build.SOC_MODEL style (Android 12+)
        assert_eq!(find(&sig("SM8550", "", "")).unwrap().soc.id, "sd8g2");
        assert_eq!(find(&sig("Tensor G3", "", "")).unwrap().soc.id, "tensor3");
        // platform codename style
        assert_eq!(find(&sig("", "kalama", "qcom")).unwrap().soc.id, "sd8g2");
        assert_eq!(find(&sig("", "msm8916", "qcom")).unwrap().soc.id, "sd410");
        assert_eq!(find(&sig("", "mt6765", "mt6765")).unwrap().soc.id, "mt6765");
        assert_eq!(find(&sig("", "universal9611", "exynos9611")).unwrap().soc.id, "exy9610");
        assert_eq!(find(&sig("", "hi3670", "kirin970")).unwrap().soc.id, "kirin970");
        assert_eq!(find(&sig("", "ums512", "")).unwrap().soc.id, "ums512");
        // cpuinfo "Hardware" style
        let s = Signals {
            cpu_hw: "Qualcomm Technologies, Inc MSM8953".into(),
            ..Default::default()
        };
        assert_eq!(find(&s).unwrap().soc.id, "sd625");
        // suffix variants still match
        assert_eq!(find(&sig("MT6877V/ZA", "", "")).unwrap().soc.id, "mt6877");
    }

    #[test]
    fn more_specific_alias_wins() {
        assert_eq!(find(&sig("snapdragon8elitegen5", "", "")).unwrap().soc.id, "sd8elite5");
        assert_eq!(find(&sig("dimensity9000plus", "", "")).unwrap().soc.id, "mt6983");
    }

    #[test]
    fn unknown_chip_is_none() {
        assert!(find(&sig("ZZ9999", "futurechip", "futurechip")).is_none());
        assert!(find(&Signals::default()).is_none());
    }

    #[test]
    fn brands() {
        let mut s = Signals {
            brand: "itel".into(),
            ..Default::default()
        };
        assert_eq!(brand_delta(&s), -6);
        s.brand = "samsung".into();
        assert_eq!(brand_delta(&s), 0);
    }
}
