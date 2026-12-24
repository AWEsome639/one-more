// One More periodic-task RULES ORACLE (RC683 slice).
// Pure JS reference of the proposed offline ledger; NOT yet imported by the ArkTS app.
// Calendar uses local civil dates for "today" and UTC date-only arithmetic for boundaries,
// so DST changes never add/drop an hour from day counts.
export const DAY_MS = 86400000;
export const MAX_SESSION_MS = 4 * 60 * 60 * 1000;
export const KINDS = Object.freeze(['daily', 'weekly', 'monthly', 'yearly']);
export const METRICS = Object.freeze(['plays', 'solved', 'minutes', 'distinctGames', 'activeDays']);
export const WEEK_STARTS = Object.freeze([0, 1, 2, 3, 4, 5, 6]); // JS getUTCDay: 0 Sun .. 6 Sat

export function localDay(nowMs) {
  if (!Number.isFinite(nowMs)) throw new TypeError('nowMs must be finite');
  const d = new Date(nowMs);
  return Math.floor(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / DAY_MS);
}
export function dayString(day) {
  if (!Number.isInteger(day)) throw new TypeError('day must be integer');
  return new Date(day * DAY_MS).toISOString().slice(0, 10);
}
export function dayOfWeek(day) { return new Date(day * DAY_MS).getUTCDay(); }
export function nextWeekdayAtOrAfter(day, weekday) {
  return day + ((weekday - dayOfWeek(day) + 7) % 7);
}
function monthStartDay(year, monthIndex) { return Math.floor(Date.UTC(year, monthIndex, 1) / DAY_MS); }
export function civilMonth(day) { const d = new Date(day * DAY_MS); return { year: d.getUTCFullYear(), monthIndex: d.getUTCMonth() }; }

export function naturalBounds(kind, day) {
  if (kind === 'daily') return [day, day + 1];
  if (kind === 'monthly') {
    const c = civilMonth(day);
    return [monthStartDay(c.year, c.monthIndex), monthStartDay(c.year, c.monthIndex + 1)];
  }
  if (kind === 'yearly') {
    const y = new Date(day * DAY_MS).getUTCFullYear();
    return [monthStartDay(y, 0), monthStartDay(y + 1, 0)];
  }
  throw new Error('not natural kind: ' + kind);
}

export function freshState() {
  return { version: 1, weekStart: 1, pending: null, maxSeenDay: null, periods: {}, active: {}, claims: {}, seenEvents: {} };
}
export function cloneState(s) { return JSON.parse(JSON.stringify(s)); }

export const TASKS = Object.freeze([
  Object.freeze({ id: 'daily_play_1', kind: 'daily', metric: 'plays', target: 1, reward: 'xp:10' }),
  Object.freeze({ id: 'daily_solved_1', kind: 'daily', metric: 'solved', target: 1, reward: 'xp:12' }),
  Object.freeze({ id: 'weekly_active_5', kind: 'weekly', metric: 'activeDays', target: 5, reward: 'badge:steady_week' }),
  Object.freeze({ id: 'weekly_distinct_4', kind: 'weekly', metric: 'distinctGames', target: 4, reward: 'xp:40' }),
  Object.freeze({ id: 'weekly_solved_10', kind: 'weekly', metric: 'solved', target: 10, reward: 'decor:sprout_pot' }),
  Object.freeze({ id: 'monthly_minutes_120', kind: 'monthly', metric: 'minutes', target: 120, reward: 'badge:monthly_focus' }),
  Object.freeze({ id: 'monthly_distinct_6', kind: 'monthly', metric: 'distinctGames', target: 6, reward: 'title:curious' }),
  Object.freeze({ id: 'monthly_solved_20', kind: 'monthly', metric: 'solved', target: 20, reward: 'xp:150' }),
  Object.freeze({ id: 'yearly_active_60', kind: 'yearly', metric: 'activeDays', target: 60, reward: 'title:persistent' }),
  Object.freeze({ id: 'yearly_minutes_1200', kind: 'yearly', metric: 'minutes', target: 1200, reward: 'decor:year_lantern' }),
  Object.freeze({ id: 'yearly_solved_120', kind: 'yearly', metric: 'solved', target: 120, reward: 'badge:year_star' }),
  Object.freeze({ id: 'yearly_active_30', kind: 'yearly', metric: 'activeDays', target: 30, reward: 'xp:600' }),
]);
const TASK_MAP = new Map(TASKS.map(t => [t.id, t]));

function newPeriod(kind, startDay, endDay) {
  if (!(Number.isInteger(startDay) && Number.isInteger(endDay) && endDay > startDay)) throw new Error('bad bounds');
  return { id: kind + ':' + dayString(startDay), kind, startDay, endDay, counts: { plays: 0, solved: 0, ms: 0, games: [], days: [] } };
}
function alignedWeekStart(day, weekStart) { return day - ((dayOfWeek(day) - weekStart + 7) % 7); }
function integerWeekStart(v, label) {
  if (!Number.isInteger(v) || v < 0 || v > 6) throw new RangeError(label + ' must be integer 0..6');
  return v;
}
function pendingTarget(baseEndDay, desiredWeekStart) {
  // A schedule change can only lengthen the current period to at least one full extra week.
  return nextWeekdayAtOrAfter(baseEndDay + 7, desiredWeekStart);
}
function nextPeriod(state, kind, startDay, endDay) {
  const p = newPeriod(kind, startDay, endDay);
  if (Object.prototype.hasOwnProperty.call(state.periods, p.id)) throw new Error('duplicate period id ' + p.id);
  state.periods[p.id] = p;
  state.active[kind] = p.id;
  return p;
}

/** Reconcile lazily at any wall-clock instant. Never reopens a closed/replaced period. */
export function reconcile(state, nowMs) {
  const today = localDay(nowMs);
  if (!Number.isInteger(state.maxSeenDay) || today > state.maxSeenDay) state.maxSeenDay = today;
  for (const kind of KINDS) {
    const activeId = state.active[kind];
    let cur = activeId === undefined ? null : state.periods[activeId];
    if (kind !== 'weekly') {
      if (cur !== null && today >= cur.startDay && today < cur.endDay) continue;
      if (cur !== null && today < cur.startDay) continue; // clock wound back: do not reopen past rewards
      const b = naturalBounds(kind, today);
      if (cur === null || today >= cur.endDay) nextPeriod(state, kind, b[0], b[1]);
      continue;
    }
    // Weekly schedule: Monday default; user-selectable Sunday..Saturday.
    if (cur === null) {
      if (state.pending !== null) { state.weekStart = integerWeekStart(state.pending.weekStart, 'pending.weekStart'); state.pending = null; }
      const ws = integerWeekStart(state.weekStart, 'weekStart');
      const start = alignedWeekStart(today, ws);
      nextPeriod(state, 'weekly', start, start + 7);
      continue;
    }
    if (state.pending !== null) {
      const pend = state.pending;
      const desired = integerWeekStart(pend.weekStart, 'pending.weekStart');
      const eff = pend.effectiveDay;
      if (!Number.isInteger(eff) || eff < pend.baseEndDay + 7 || eff <= cur.startDay) throw new Error('invalid pending schedule');
      if (today < pend.baseEndDay) { cur.endDay = eff; continue; }
      if (today < eff) { cur.endDay = eff; continue; }
      // Effective boundary reached: retire the old id, adopt user choice, start regular 7-day week.
      state.weekStart = desired;
      state.pending = null;
      const start = alignedWeekStart(today, desired);
      if (start < eff) throw new Error('schedule gap/overlap');
      nextPeriod(state, 'weekly', start, start + 7);
      continue;
    }
    if (today >= cur.startDay && today < cur.endDay) continue;
    if (today < cur.startDay) continue; // clock wound back: closed period stays closed
    // Clock jumped forward (including over many weeks): materialize only the current regular week.
    const ws = integerWeekStart(state.weekStart, 'weekStart');
    const start = alignedWeekStart(today, ws);
    if (start < cur.endDay) throw new Error('weekly overlap');
    nextPeriod(state, 'weekly', start, start + 7);
  }
  return state;
}

/** Requested preference is pending; it never instantly resets progress or shortens a period. */
export function requestWeekStart(state, desired, nowMs) {
  integerWeekStart(desired, 'desired week start');
  reconcile(state, nowMs);
  const cur = state.periods[state.active.weekly];
  if (desired === state.weekStart) {
    if (state.pending !== null) {
      const originalEnd = state.pending.baseEndDay;
      cur.endDay = originalEnd;
      state.pending = null;
      // If the original boundary already passed while pending, roll normally under old choice.
      reconcile(state, nowMs);
      return { ok: true, pending: null, cancelled: true };
    }
    return { ok: false, reason: 'unchanged' };
  }
  const baseEndDay = state.pending !== null ? state.pending.baseEndDay : cur.endDay;
  const effectiveDay = pendingTarget(baseEndDay, desired);
  const pending = { weekStart: desired, baseEndDay, effectiveDay };
  state.pending = pending;
  cur.endDay = effectiveDay;
  return { ok: true, pending, cancelled: false };
}

function countedIn(period, day) { return day >= period.startDay && day < period.endDay; }

/** Record one settled game. event.id is an idempotency key chosen by the caller/settlement journal. */
export function recordEvent(state, event) {
  if (event === null || typeof event !== 'object') throw new TypeError('event required');
  const id = String(event.id || '');
  if (id.length === 0) throw new Error('event.id required for idempotent progress');
  if (!Number.isFinite(event.atMs)) throw new TypeError('event.atMs finite required');
  reconcile(state, event.atMs);
  if (state.seenEvents[id] === true) return { accepted: false, reason: 'duplicate-event' };
  state.seenEvents[id] = true;
  const day = localDay(event.atMs);
  // Monotonic high-water day: a clock wound back must not farm stale-dated progress,
  // even when that earlier day sits inside the still-active week/month/year.
  if (day < state.maxSeenDay) return { accepted: false, reason: 'stale-clock' };
  const gameId = String(event.gameId || '');
  const solved = event.solved === true;
  const duration = Number.isFinite(event.durationMs) ? Math.max(0, Math.min(MAX_SESSION_MS, event.durationMs)) : 0;
  let countedKinds = 0;
  for (const kind of KINDS) {
    const p = state.periods[state.active[kind]];
    if (!countedIn(p, day)) continue; // stale clock / out-of-active event: no backfill
    p.counts.plays += 1;
    if (solved) p.counts.solved += 1;
    p.counts.ms += duration;
    if (gameId.length > 0 && !p.counts.games.includes(gameId)) p.counts.games.push(gameId);
    const ds = dayString(day);
    if (!p.counts.days.includes(ds)) p.counts.days.push(ds);
    countedKinds += 1;
  }
  return { accepted: true, countedKinds };
}

export function metricValue(period, metric) {
  const c = period.counts;
  if (metric === 'plays') return c.plays;
  if (metric === 'solved') return c.solved;
  if (metric === 'minutes') return Math.floor(c.ms / 60000);
  if (metric === 'distinctGames') return c.games.length;
  if (metric === 'activeDays') return c.days.length;
  throw new Error('unknown metric ' + metric);
}
function inspectTask(state, task, nowMs) {
  reconcile(state, nowMs);
  const p = state.periods[state.active[task.kind]];
  const key = p.id + '|' + task.id;
  const claimed = Object.prototype.hasOwnProperty.call(state.claims, key);
  const value = metricValue(p, task.metric);
  return { taskId: task.id, kind: task.kind, periodId: p.id, periodStart: dayString(p.startDay), periodEndExclusive: dayString(p.endDay), value, target: task.target, completed: value >= task.target, claimed, claimable: value >= task.target && !claimed, reward: task.reward, claimKey: key };
}
export function status(state, nowMs) {
  reconcile(state, nowMs);
  return TASKS.map(t => inspectTask(state, t, nowMs));
}
export const COLLECTIBLE_REWARDS = Object.freeze(['badge:steady_week', 'badge:monthly_focus', 'badge:year_star', 'decor:sprout_pot', 'decor:year_lantern', 'title:curious', 'title:persistent']);
export function isSupportedReward(reward) {
  if (typeof reward !== 'string') return false;
  if (reward.startsWith('xp:')) { const n = Number(reward.slice(3)); return Number.isInteger(n) && n > 0; }
  return COLLECTIBLE_REWARDS.includes(reward);
}
export function claim(state, taskId, nowMs) {
  const task = TASK_MAP.get(taskId);
  if (!task) return { ok: false, reason: 'unknown-task' };
  const info = inspectTask(state, task, nowMs);
  if (info.claimed) return { ok: false, reason: 'already-claimed', info };
  if (!info.completed) return { ok: false, reason: 'not-completed', info };
  // RC689: positive integer XP and the closed badge/decor/title catalog issue one permanent receipt.
  if (!isSupportedReward(task.reward)) return { ok: false, reason: 'reward-not-implemented', info };
  const receipt = { key: info.claimKey, taskId, periodId: info.periodId, kind: task.kind, reward: task.reward, claimedAtMs: nowMs };
  state.claims[info.claimKey] = receipt;
  return { ok: true, receipt, info };
}
export function serialize(state) { return JSON.stringify(state); }
export function deserialize(raw) {
  try {
    const s = JSON.parse(raw);
    if (s === null || typeof s !== 'object' || s.version !== 1) return freshState();
    if (!Number.isInteger(s.weekStart) || s.weekStart < 0 || s.weekStart > 6) return freshState();
    if (typeof s.periods !== 'object' || s.periods === null || typeof s.active !== 'object' || s.active === null || typeof s.claims !== 'object' || s.claims === null || typeof s.seenEvents !== 'object' || s.seenEvents === null) return freshState();
    return s;
  } catch { return freshState(); }
}
