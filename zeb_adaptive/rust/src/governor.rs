//! Frame governor.
//!
//! The hardware database and the static score are an educated guess. This is the part that
//! makes the system correct itself: if the app really drops frames on THIS phone, quality is
//! lowered one step at a time (quietly, with the animations scaled down smoothly) and it comes
//! back one step at a time when the phone has been comfortable for a while.
//!
//! Hysteresis (different delays going down and up) prevents flapping.

pub const MAX_LEVEL: i32 = 3;
const DOWN_DWELL_MS: i64 = 4_000; // minimum time between two step-downs
const UP_DWELL_MS: i64 = 30_000; // comfortable this long before stepping back up

#[derive(Clone, Debug)]
pub struct Governor {
    pub level: i32, // 0 = no reduction .. MAX_LEVEL
    bad_streak: i32,
    last_change_ms: i64,
    good_since_ms: i64, // -1 = not currently good
    last_seq: i64,
}

impl Default for Governor {
    fn default() -> Self {
        Governor { level: 0, bad_streak: 0, last_change_ms: -1_000_000, good_since_ms: -1, last_seq: 0 }
    }
}

impl Governor {
    pub fn reset(&mut self) {
        *self = Governor::default();
    }

    /// `budget_ms10`: frame budget in tenths of a ms (60 fps = 166).
    /// `max_level`: never reduce more than the tier can still lose.
    /// `sensitive`: the SoC is known to throttle, so react after one bad window instead of two.
    #[allow(clippy::too_many_arguments)]
    pub fn update(
        &mut self,
        now_ms: i64,
        valid: bool,
        seq: i64,
        p95_ms10: i32,
        drop_pct: i32,
        budget_ms10: i32,
        sensitive: bool,
        max_level: i32,
    ) -> i32 {
        if now_ms < self.last_change_ms {
            // clock restarted (reboot): forget the old timestamps so nothing stays frozen
            self.last_change_ms = -1_000_000;
            self.good_since_ms = -1;
        }
        let cap = max_level.clamp(0, MAX_LEVEL);
        if self.level > cap {
            self.level = cap;
        }
        if !valid || budget_ms10 <= 0 {
            return self.level;
        }
        if seq != 0 && seq == self.last_seq {
            return self.level; // this measurement window was already counted
        }
        self.last_seq = seq;

        let bad = p95_ms10 as i64 * 2 > budget_ms10 as i64 * 3 || drop_pct >= 12; // p95 > 1.5 x budget
        let good = (p95_ms10 as i64) * 100 <= budget_ms10 as i64 * 115 && drop_pct <= 3; // p95 <= 1.15 x budget

        if bad {
            self.good_since_ms = -1;
            self.bad_streak += 1;
            let need = if sensitive { 1 } else { 2 };
            if self.bad_streak >= need && self.level < cap && now_ms - self.last_change_ms >= DOWN_DWELL_MS {
                self.level += 1;
                self.last_change_ms = now_ms;
                self.bad_streak = 0;
            }
        } else if good {
            self.bad_streak = 0;
            if self.good_since_ms < 0 {
                self.good_since_ms = now_ms;
            }
            if self.level > 0
                && now_ms - self.good_since_ms >= UP_DWELL_MS
                && now_ms - self.last_change_ms >= UP_DWELL_MS
            {
                self.level -= 1;
                self.last_change_ms = now_ms;
                self.good_since_ms = now_ms;
            }
        } else {
            // in between: hold the current level
            self.bad_streak = 0;
            self.good_since_ms = -1;
        }
        self.level
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const BUDGET: i32 = 166; // 60 fps

    fn bad(g: &mut Governor, t: i64, seq: i64, sensitive: bool) -> i32 {
        g.update(t, true, seq, 400, 30, BUDGET, sensitive, 3)
    }
    fn good(g: &mut Governor, t: i64, seq: i64) -> i32 {
        g.update(t, true, seq, 150, 0, BUDGET, false, 3)
    }

    #[test]
    fn steps_down_after_two_bad_windows() {
        let mut g = Governor::default();
        assert_eq!(bad(&mut g, 10_000, 1, false), 0); // first bad: wait
        assert_eq!(bad(&mut g, 13_000, 2, false), 1); // second bad: step down
    }

    #[test]
    fn sensitive_soc_reacts_immediately() {
        let mut g = Governor::default();
        assert_eq!(bad(&mut g, 10_000, 1, true), 1);
    }

    #[test]
    fn never_steps_down_faster_than_dwell() {
        let mut g = Governor::default();
        bad(&mut g, 10_000, 1, true);
        assert_eq!(bad(&mut g, 11_000, 2, true), 1); // only 1 s later: hold
        assert_eq!(bad(&mut g, 14_100, 3, true), 2);
    }

    #[test]
    fn same_window_is_not_counted_twice() {
        let mut g = Governor::default();
        assert_eq!(bad(&mut g, 10_000, 7, false), 0);
        assert_eq!(bad(&mut g, 20_000, 7, false), 0); // same seq
        assert_eq!(bad(&mut g, 30_000, 8, false), 1);
    }

    #[test]
    fn recovers_slowly_when_comfortable() {
        let mut g = Governor {
            level: 2,
            last_change_ms: 0,
            ..Default::default()
        };
        assert_eq!(good(&mut g, 5_000, 1), 2);
        assert_eq!(good(&mut g, 20_000, 2), 2); // not long enough
        assert_eq!(good(&mut g, 36_000, 3), 1); // 31 s comfortable
        assert_eq!(good(&mut g, 50_000, 4), 1); // dwell restarts
        assert_eq!(good(&mut g, 67_000, 5), 0);
    }

    #[test]
    fn middle_zone_holds() {
        let mut g = Governor {
            level: 1,
            last_change_ms: 0,
            ..Default::default()
        };
        // p95 = 1.3 x budget: neither bad nor good
        for i in 0..20 {
            assert_eq!(g.update(10_000 + i * 5_000, true, i + 1, 215, 5, BUDGET, false, 3), 1);
        }
    }

    #[test]
    fn respects_cap_and_floor() {
        let mut g = Governor::default();
        for i in 0..20 {
            bad(&mut g, 10_000 + i * 5_000, i + 1, true);
        }
        assert_eq!(g.level, 3);
        // tier can only lose 1 more: level is pulled down to the cap
        assert_eq!(g.update(500_000, false, 0, 0, 0, BUDGET, false, 1), 1);
    }

    #[test]
    fn invalid_or_missing_data_changes_nothing() {
        let mut g = Governor {
            level: 2,
            ..Default::default()
        };
        assert_eq!(g.update(1, false, 1, 999, 99, BUDGET, true, 3), 2);
        assert_eq!(g.update(1, true, 2, 999, 99, 0, true, 3), 2);
    }

    #[test]
    fn clock_restart_does_not_freeze_it() {
        let mut g = Governor::default();
        bad(&mut g, 900_000, 1, true); // level 1, last_change 900_000
        // phone rebooted: now_ms is small again
        assert_eq!(bad(&mut g, 10_000, 2, true), 2);
    }
}
