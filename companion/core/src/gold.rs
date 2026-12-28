//! Gold over time, the way the addon's History.lua works it out: what one character or
//! several together had on a day, and what changed since.
use crate::model::Character;

/// Every known point of a character, oldest first, with today's gold as the last: the
/// day and the copper.
pub fn points(c: &Character) -> Vec<(i64, i64)> {
    let mut out: Vec<(i64, i64)> = c.history.iter().map(|(day, silver)| (*day, silver.saturating_mul(100))).collect();
    let seen = if c.gold_day > 0 { c.gold_day } else { c.part_seen("gold").div_euclid(86_400) };
    // Days end at the player's own midnight, which can be on either side of this one.
    let day = out.last().map_or(seen, |(last, _)| seen.max(last + 1));
    out.push((day, c.money));
    out
}

/// One line of a chart: some characters together.
#[derive(Debug, Clone)]
pub struct Line {
    members: Vec<Vec<(i64, i64)>>,
    /// The first day anything is known about.
    pub first: i64,
    pub now: i64,
}

impl Line {
    pub fn of(members: Vec<Vec<(i64, i64)>>) -> Line {
        let first = members.iter().map(|m| m[0].0).min().unwrap_or(0);
        let now = members.iter().map(|m| m[m.len() - 1].1).sum();
        Line { members, first, now }
    }

    pub fn together(lines: Vec<Line>) -> Line {
        Line::of(lines.into_iter().flat_map(|l| l.members).collect())
    }

    pub fn last(&self) -> i64 {
        self.members.iter().map(|m| m[m.len() - 1].0).max().unwrap_or(0)
    }

    /// Before the first record of a character, what it had then: one that is new here
    /// doesn't look like income.
    pub fn at(&self, day: i64) -> i64 {
        self.members.iter().map(|m| m[m.partition_point(|(d, _)| *d <= day).max(1) - 1].1).sum()
    }

    pub fn change(&self, today: i64, days: i64) -> i64 {
        self.now - self.at((today - days).max(self.first))
    }

    /// The most there ever was, and when.
    pub fn peak(&self, today: i64) -> (i64, i64) {
        let mut days: Vec<i64> = self.members.iter().flatten().map(|(day, _)| *day).filter(|day| *day < today).collect();
        days.sort_unstable();
        days.dedup();
        days.into_iter().rev().map(|day| (self.at(day), day)).fold((self.now, today), |most, one| if one.0 >= most.0 { one } else { most })
    }
}

/// The days to draw: every one of a few weeks, and fewer the longer it is.
pub fn chart_days(first: i64, today: i64, most: i64) -> Vec<i64> {
    let step = ((today - first + most - 1) / most).max(1);
    let mut days: Vec<i64> = (first..=today).rev().step_by(step as usize).collect();
    if days.last() != Some(&first) {
        days.push(first);
    }
    days.reverse();
    days
}

/// Where the side of a chart begins and ends, in copper.
pub fn chart_scale(low: i64, high: i64) -> (i64, i64) {
    // A small change to a large amount still shows, and otherwise it starts at nothing.
    let low = if (low as f64) < high as f64 * 0.6 { 0 } else { low };
    let spread = (high - low).max(100) as f64;
    let steps = (0..).flat_map(|size| [1, 2, 5].map(|part| 100 * part * 10_i64.pow(size)));
    let step = steps.take(48).find(|step| spread / *step as f64 <= 4.5).unwrap_or(100);
    let (bottom, top) = (low.div_euclid(step) * step, (high + step - 1).div_euclid(step) * step);
    (bottom, if top == bottom { top + step } else { top })
}
