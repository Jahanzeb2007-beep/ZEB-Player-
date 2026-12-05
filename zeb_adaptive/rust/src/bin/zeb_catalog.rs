//! CI tool: runs EVERY chip in the built-in database at every common RAM size and every Android
//! version, checks the safety rules, and prints a markdown report (the "tick table").
//! Exit code 1 if any rule is broken.

use zeb_brain::governor::Governor;
use zeb_brain::policy::{self, tier_from_score};
use zeb_brain::signals::Signals;
use zeb_brain::socdb;

const RAMS: [i32; 7] = [1024, 2048, 3072, 4096, 6144, 8192, 12288];
const LETTERS: [char; 5] = ['N', 'L', 'M', 'H', 'F'];

fn typical(class: u8, year: i32, ram: i32) -> Signals {
    let (cores, khz) = match class {
        0 => (4, 1_300_000),
        1 => (8, 1_800_000),
        2 => (8, 2_300_000),
        3 => (8, 2_800_000),
        _ => (8, 3_300_000),
    };

    Signals {
        api: (21 + ((year - 2014) as f32 * 1.5) as i32).clamp(21, 36),
        ram_total_mb: ram,
        cores,
        cpu_max_khz: khz,
        abis: "arm64-v8a,armeabi-v7a".into(),
        battery_pct: 80,
        refresh_hz: 60,
        ..Default::default()
    }
}

fn valid(d: &policy::Decision) -> bool {
    d.tier <= 4
        && d.eff_tier <= d.tier
        && (0..=100).contains(&d.score)
        && (0..=100).contains(&d.quality)
        && (24..=120).contains(&d.target_fps)
        && d.image_cache_mb >= 4
        && (16..=128).contains(&d.demux_mb)
        && d.decode_threads >= 0
        && (40..=100).contains(&d.anim_scale_pct)
}

fn main() {
    let db = socdb::db();
    let mut problems: Vec<String> = Vec::new();
    let mut class_sum = [[0i32; 7]; 5];
    let mut class_cnt = [0i32; 5];

    println!("## Hardware catalog: {} chips x {} RAM sizes\n", db.socs.len(), RAMS.len());
    println!("Tier letters: N nano, L low, M mid, H high, F flagship. Every chip is also matched by its own name to prove the database lookup works.\n");
    println!("| Vendor | Chip | class | year | 1 GB | 2 GB | 3 GB | 4 GB | 6 GB | 8 GB | 12 GB | lookup |");
    println!("|---|---|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|");

    for soc in &db.socs {
        let mut row = String::new();
        let mut prev: i32 = -1;
        for (ri, ram) in RAMS.iter().enumerate() {
            let mut s = typical(soc.class, soc.year, *ram);
            s.platform = soc.aliases[0].clone(); // match by the chip's own first alias
            let d = policy::decide(&mut Governor::default(), &s);
            if !valid(&d) {
                problems.push(format!("{} @{}MB: invalid decision", soc.id, ram));
            }
            if (d.tier as i32) < prev {
                problems.push(format!("{} : tier drops when RAM grows ({} MB)", soc.id, ram));
            }
            prev = d.tier as i32;
            if !soc.has_flag('E') {
                class_sum[soc.class as usize][ri] += d.tier as i32;
            }
            row.push_str(&format!(" {} |", LETTERS[(d.tier as usize).min(4)]));
        }
        if !soc.has_flag('E') {
            class_cnt[soc.class as usize] += 1;
        }
        // lookup proof: the chip must be found by each of its aliases
        let mut lookup_ok = true;
        for a in &soc.aliases {
            let s = Signals {
                soc_model: a.clone(),
                ..Default::default()
            };
            match socdb::find(&s) {
                Some(m) if m.soc.id == soc.id => {}
                _ => lookup_ok = false,
            }
        }
        if !lookup_ok {
            problems.push(format!("{}: an alias does not find its own chip", soc.id));
        }
        println!(
            "| {} | {} | {} | {} |{} {} |",
            soc.vendor,
            soc.name,
            soc.class,
            soc.year,
            row,
            if lookup_ok { "ok" } else { "FAIL" }
        );
    }

    // class ordering: on average a higher class must never get a lower tier at the same RAM
    println!("\n## Average tier per chip class (must rise with class)\n");
    println!("| class | chips | 1 GB | 2 GB | 3 GB | 4 GB | 6 GB | 8 GB | 12 GB |");
    println!("|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|:-:|");
    for c in 0..5usize {
        if class_cnt[c] == 0 {
            continue;
        }
        let avgs: Vec<f32> = (0..7).map(|r| class_sum[c][r] as f32 / class_cnt[c] as f32).collect();
        println!(
            "| {} | {} | {} |",
            c,
            class_cnt[c],
            avgs.iter().map(|a| format!("{:.1}", a)).collect::<Vec<_>>().join(" | ")
        );
        if c > 0 && class_cnt[c - 1] > 0 {
            for r in 0..7 {
                let prev_avg = class_sum[c - 1][r] as f32 / class_cnt[c - 1] as f32;
                if avgs[r] + 0.001 < prev_avg {
                    problems.push(format!("class {} has a lower average tier than class {} at {} MB", c, c - 1, RAMS[r]));
                }
            }
        }
    }

    // hard expectations
    for soc in db.socs.iter().filter(|s| !s.has_flag('E')) {
        let weak = policy::decide(&mut Governor::default(), &typical(soc.class, soc.year, 3072));
        if soc.class == 0 && weak.tier > 1 {
            problems.push(format!("{}: class 0 chip at 3 GB must stay nano/low", soc.id));
        }
        let strong = policy::decide(&mut Governor::default(), &typical(soc.class, soc.year, 8192));
        if soc.class == 4 && strong.tier < 3 {
            problems.push(format!("{}: class 4 chip at 8 GB must be high/flagship", soc.id));
        }
    }

    // every Android version, past and (unknown) future
    println!("\n## Android versions 5 to 17 and beyond (same mid-range phone: 4 GB RAM, 8 cores @ 2.3 GHz)\n");
    println!("| API | Android | tier | score | fps | effects |");
    println!("|:-:|:-:|:-:|:-:|:-:|:-:|");
    let names = [
        (21, "5.0"), (22, "5.1"), (23, "6"), (24, "7"), (25, "7.1"), (26, "8"), (27, "8.1"), (28, "9"), (29, "10"),
        (30, "11"), (31, "12"), (32, "12L"), (33, "13"), (34, "14"), (35, "15"), (36, "16"), (37, "17"), (38, "future"),
        (41, "future"), (60, "future"),
    ];
    let mut prev_score = -1;
    for (api, name) in names {
        let mut s = typical(2, 2021, 4096);
        s.api = api;
        let d = policy::decide(&mut Governor::default(), &s);
        if !valid(&d) {
            problems.push(format!("API {}: invalid decision", api));
        }
        if d.score < prev_score {
            problems.push(format!("API {}: score drops on a newer Android", api));
        }
        prev_score = d.score;
        println!("| {} | {} | {} | {} | {} | {} |", api, name, LETTERS[(d.tier as usize).min(4)], d.score, d.target_fps, d.effects);
    }

    // live pressure table
    println!("\n## Live conditions on one flagship (never raises, only lowers)\n");
    println!("| condition | tier now | quality | fps |");
    println!("|---|:-:|:-:|:-:|");
    let base = typical(4, 2024, 12288);
    type CondFn = Box<dyn Fn(&mut Signals)>;
    let conds: [(&str, CondFn); 7] = [
        ("normal", Box::new(|_s| {})),
        ("phone warm (thermal moderate)", Box::new(|s| s.thermal = 2)),
        ("phone hot (thermal severe)", Box::new(|s| s.thermal = 3)),
        ("battery saver on", Box::new(|s| s.power_save = true)),
        ("battery 10%, not charging", Box::new(|s| s.battery_pct = 10)),
        ("memory pressure critical", Box::new(|s| s.mem_pressure = 2)),
        ("only 150 MB RAM free", Box::new(|s| s.ram_avail_mb = 150)),
    ];
    let norm = policy::decide(&mut Governor::default(), &base);
    for (name, f) in conds.iter() {
        let mut s = base.clone();
        f(&mut s);
        let d = policy::decide(&mut Governor::default(), &s);
        if d.eff_tier > norm.eff_tier || d.quality > norm.quality {
            problems.push(format!("condition '{}' raised quality", name));
        }
        println!("| {} | {} | {} | {} |", name, LETTERS[(d.eff_tier as usize).min(4)], d.quality, d.target_fps);
    }
    let _ = tier_from_score(0);

    if problems.is_empty() {
        println!("\n**RESULT: all {} chips, {} RAM sizes and every Android version passed.**", db.socs.len(), RAMS.len());
    } else {
        println!("\n**RESULT: {} PROBLEM(S)**\n", problems.len());
        for p in &problems {
            println!("- {}", p);
        }
        std::process::exit(1);
    }
}
