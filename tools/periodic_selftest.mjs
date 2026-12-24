// Executable contract tests for the RC683 periodic-task rules oracle.
import assert from 'node:assert/strict';
import * as P from './periodic_core.mjs';
const DAY = P.DAY_MS;
const at = (y, m, d, hh = 12) => new Date(y, m - 1, d, hh, 0, 0, 0).getTime();
const ds = d => P.dayString(d);
const utcDay = iso => Math.floor(Date.parse(iso + 'T00:00:00Z') / DAY);
let passed = 0;
function test(name, fn) { fn(); passed++; console.log('PASS ' + name); }

test('Gregorian month lengths incl leap years', () => {
  const cases = [[2023, 2, 28], [2024, 2, 29], [2100, 2, 28], [2000, 2, 29], [2024, 1, 31], [2024, 4, 30], [2024, 12, 31]];
  for (const [y, m, dim] of cases) {
    const day = utcDay(`${y}-${String(m).padStart(2, '0')}-${String(dim).padStart(2, '0')}`);
    const [s, e] = P.naturalBounds('monthly', day);
    assert.equal(ds(s), `${y}-${String(m).padStart(2, '0')}-01`);
    assert.equal(e - s, dim);
    const next = P.civilMonth(day);
    const [ns] = P.naturalBounds('monthly', e);
    assert.equal(ns, e);
    assert.notDeepEqual(next, P.civilMonth(s - 1));
  }
});
test('Year boundaries include leap and century non-leap', () => {
  assert.deepEqual(P.naturalBounds('yearly', utcDay('2024-12-31')).map(ds), ['2024-01-01', '2025-01-01']);
  assert.equal(P.naturalBounds('yearly', utcDay('2024-02-29'))[1] - P.naturalBounds('yearly', utcDay('2024-02-29'))[0], 366);
  assert.equal(P.naturalBounds('yearly', utcDay('2100-03-01'))[1] - P.naturalBounds('yearly', utcDay('2100-03-01'))[0], 365);
});
test('Seven week starts: every day belongs to exactly one aligned seven-day week', () => {
  let checks = 0;
  for (const ws of P.WEEK_STARTS) {
    for (const iso of ['2023-12-31', '2024-01-01', '2024-02-29', '2024-03-01', '2024-12-31', '2025-01-01', '2025-03-31', '2026-01-04']) {
      const s = P.freshState(); s.weekStart = ws;
      P.reconcile(s, at(Number(iso.slice(0, 4)), Number(iso.slice(5, 7)), Number(iso.slice(8, 10))));
      const p = s.periods[s.active.weekly];
      assert.equal(P.dayOfWeek(p.startDay), ws);
      assert.equal(p.endDay - p.startDay, 7);
      const day = utcDay(iso); assert(p.startDay <= day && day < p.endDay);
      const next = P.daysAfter ? null : p.endDay; assert.equal(P.dayOfWeek(next), ws);
      checks++;
    }
  }
  assert.equal(checks, 56);
});
test('All 42 ordered schedule changes lengthen, never shrink or overlap; effective on chosen weekday', () => {
  let transitions = 0;
  for (const oldWs of P.WEEK_STARTS) for (const newWs of P.WEEK_STARTS) {
    if (oldWs === newWs) continue;
    const s = P.freshState(); s.weekStart = oldWs;
    const t0 = at(2024, 1, 10); P.reconcile(s, t0);
    const old = s.periods[s.active.weekly]; const oldId = old.id; const baseEnd = old.endDay;
    const req = P.requestWeekStart(s, newWs, t0);
    assert.equal(req.ok, true); assert.equal(s.weekStart, oldWs); assert.equal(s.active.weekly, oldId);
    const eff = req.pending.effectiveDay;
    assert(eff >= baseEnd + 7); assert.equal(P.dayOfWeek(eff), newWs); assert.equal(old.endDay, eff);
    // Before effective boundary progress still belongs to original old id.
    const before = (eff - 1) * DAY + 12 * 3600000;
    P.reconcile(s, before); assert.equal(s.active.weekly, oldId); assert.equal(s.weekStart, oldWs);
    // At effective boundary new regular week begins; old id remains immutable history.
    const r = P.recordEvent(s, { id: 't:' + oldWs + '>' + newWs, atMs: eff * DAY + 12 * 3600000, gameId: 'g', solved: true, durationMs: 60000 });
    assert.equal(r.accepted, true); assert.equal(s.weekStart, newWs); assert.equal(s.pending, null);
    const nw = s.periods[s.active.weekly];
    assert.equal(nw.startDay, eff); assert.equal(nw.endDay, eff + 7); assert.notEqual(nw.id, oldId);
    assert.equal(s.periods[oldId].endDay, eff);
    transitions++;
  }
  assert.equal(transitions, 42);
});
test('Daily/weekly/monthly/yearly natural boundaries and reset without losing history', () => {
  const s = P.freshState(); s.weekStart = 1;
  const jan31 = at(2024, 1, 31, 23); const feb1 = at(2024, 2, 1, 0); const dec31 = at(2024, 12, 31, 23); const jan1 = at(2025, 1, 1, 0);
  P.reconcile(s, jan31);
  assert.equal(P.dayString(s.periods[s.active.daily].startDay), '2024-01-31');
  assert.equal(P.dayString(s.periods[s.active.monthly].startDay), '2024-01-01');
  assert.equal(P.dayString(s.periods[s.active.yearly].startDay), '2024-01-01');
  const janId = s.active.monthly, yId = s.active.yearly;
  P.recordEvent(s, { id: 'a', atMs: jan31, gameId: 'chess', solved: true, durationMs: 120000 });
  assert.deepEqual(P.status(s, jan31).find(x => x.taskId === 'daily_solved_1').completed, true);
  assert.equal(P.claim(s, 'daily_solved_1', jan31).ok, true);
  assert.equal(P.claim(s, 'daily_solved_1', jan31).reason, 'already-claimed');
  P.reconcile(s, feb1); assert.notEqual(s.active.daily, 'daily:2024-01-31');
  assert.notEqual(s.active.monthly, janId); assert.equal(s.active.yearly, yId);
  assert.equal(P.status(s, feb1).find(x => x.taskId === 'daily_solved_1').value, 0);
  assert.equal(P.claim(s, 'daily_solved_1', feb1).reason, 'not-completed');
  P.reconcile(s, dec31); assert.equal(P.claim(s, 'yearly_minutes_1200', dec31).reason, 'not-completed');
  P.reconcile(s, jan1); assert.notEqual(s.active.yearly, yId); assert.equal(s.claims['daily:2024-01-31|daily_solved_1'].taskId, 'daily_solved_1');
});
test('Idempotent progress events and integer minute accumulation; solved differs from played', () => {
  const s = P.freshState(); const t = at(2024, 5, 6, 10);
  const ev = { id: 'settle:1', atMs: t, gameId: 'memory', solved: false, durationMs: 59000 };
  assert.equal(P.recordEvent(s, ev).accepted, true);
  assert.equal(P.recordEvent(s, ev).accepted, false);
  let info = P.status(s, t).find(x => x.taskId === 'daily_play_1');
  assert.equal(info.claimable, true); assert.equal(P.status(s, t).find(x => x.taskId === 'daily_solved_1').claimable, false);
  assert.equal(P.claim(s, 'daily_play_1', t).ok, true); assert.equal(P.claim(s, 'daily_play_1', t).ok, false);
  P.recordEvent(s, { id: 'settle:2', atMs: t + 1, gameId: 'memory', solved: true, durationMs: 1000 });
  info = P.status(s, t + 1).find(x => x.taskId === 'daily_solved_1'); assert.equal(info.value, 1); assert.equal(P.claim(s, 'daily_solved_1', t + 1).ok, true);
  const d = s.periods[s.active.daily].counts; assert.equal(d.plays, 2); assert.equal(d.solved, 1); assert.deepEqual(d.games, ['memory']); assert.equal(d.ms, 60000);
});
test('One event updates all four periods; distinct games and active days dedupe correctly', () => {
  const s = P.freshState(); let t = at(2024, 3, 4, 9); // Monday
  for (let i = 0; i < 4; i++) { P.recordEvent(s, { id: 'g' + i, atMs: t + i, gameId: ['a', 'b', 'a', 'c'][i], solved: true, durationMs: 30 * 60000 }); }
  assert.equal(P.status(s, t)[0].value, 4); // daily plays
  assert.equal(P.status(s, t).find(x => x.taskId === 'weekly_distinct_4').completed, false);
  P.recordEvent(s, { id: 'g4', atMs: t + 5, gameId: 'd', solved: false, durationMs: 0 });
  assert.equal(P.status(s, t + 5).find(x => x.taskId === 'weekly_distinct_4').value, 4);
  for (const [i, day] of [5, 6, 7, 8].entries()) P.recordEvent(s, { id: 'day' + i, atMs: at(2024, 3, day, 10), gameId: 'a', solved: false, durationMs: 0 });
  const p = s.periods[s.active.weekly]; assert.equal(p.counts.plays, 9); assert.equal(p.counts.games.length, 4); assert.equal(p.counts.days.length, 5);
  assert.equal(P.status(s, at(2024, 3, 8, 12)).find(x => x.taskId === 'weekly_active_5').completed, true);
});
test('4-hour per-settlement duration cap; negatives and NaN do not poison ledger', () => {
  const s = P.freshState(); const t = at(2024, 7, 1, 8);
  P.recordEvent(s, { id: 'long', atMs: t, gameId: 'a', solved: true, durationMs: 10 * 3600000 });
  P.recordEvent(s, { id: 'neg', atMs: t + 1, gameId: 'b', solved: true, durationMs: -50 });
  P.recordEvent(s, { id: 'nan', atMs: t + 2, gameId: 'c', solved: true, durationMs: Number.NaN });
  const c = s.periods[s.active.monthly].counts; assert.equal(c.ms, P.MAX_SESSION_MS); assert.equal(P.metricValue(s.periods[s.active.monthly], 'minutes'), 240);
  assert(Number.isFinite(c.ms));
});
test('Repeated claims blocked forever even after serialize/reload and across day/year rollover', () => {
  const s = P.freshState(); s.weekStart = 3; const t = at(2024, 8, 28, 15);
  P.recordEvent(s, { id: 'win', atMs: t, gameId: 'sudoku', solved: true, durationMs: 120000 });
  const receipt = P.claim(s, 'daily_solved_1', t).receipt;
  let restored = P.deserialize(P.serialize(s));
  assert.equal(restored.weekStart, 3); assert.equal(P.claim(restored, 'daily_solved_1', t).reason, 'already-claimed');
  restored = P.deserialize(P.serialize(restored)); P.reconcile(restored, at(2025, 1, 1)); // rollover
  assert.equal(restored.claims[receipt.key].reward, receipt.reward);
  assert.equal(P.claim(restored, 'daily_solved_1', at(2025, 1, 1)).reason, 'not-completed');
  assert.equal(P.deserialize('{broken').version, 1); assert.equal(P.deserialize('null').weekStart, 1);
  assert.equal(P.deserialize(JSON.stringify({ version: 9 })).weekStart, 1);
});
test('Claim from old week cannot be repeated by switching weekday preference after boundary', () => {
  const s = P.freshState(); s.weekStart = 1; const t = at(2024, 4, 1, 9); // Monday
  P.recordEvent(s, { id: 'monday', atMs: t, gameId: 'a', solved: true, durationMs: 0 });
  for (let i = 0; i < 3; i++) P.recordEvent(s, { id: 'monday-extra-' + i, atMs: t + i + 1, gameId: 'bcd'[i], solved: true, durationMs: 0 });
  const oldP = s.active.weekly; assert.equal(P.claim(s, 'weekly_distinct_4', t + 5).ok, true);
  const oldClaimKey = oldP + '|weekly_distinct_4';
  P.requestWeekStart(s, 0, at(2024, 4, 3, 9));
  const effective = s.periods[oldP].endDay; // Sunday boundary >= original Monday+7 -> +13 days? Monday E, next Sunday after E+7 is E+13.
  assert.equal(P.dayOfWeek(effective), 0); assert(effective >= s.periods[oldP].startDay + 14);
  assert.equal(P.claim(s, 'weekly_distinct_4', at(2024, 4, 8, 9)).reason, 'already-claimed'); // old id still current until effective, claim key unchanged
  P.reconcile(s, effective * DAY + 12 * 3600000);
  assert.notEqual(s.active.weekly, oldP); assert.equal(s.weekStart, 0);
  assert.equal(P.claim(s, 'weekly_solved_10', effective * DAY + 12 * 3600000).reason, 'not-completed');
  assert(s.claims[oldClaimKey]); assert.equal(s.claims[oldClaimKey].periodId, oldP);
  // Trying to switch back cannot recreate old period id or restore its unclaimed rewards.
  P.requestWeekStart(s, 1, effective * DAY + 13 * 3600000);
  assert.equal(Object.keys(s.periods).filter(id => id === oldP).length, 1);
});
test('Pending cancel restores original end; no early reset while pending', () => {
  const s = P.freshState(); s.weekStart = 5; // Friday
  const t = at(2024, 6, 8, 12); P.reconcile(s, t);
  const p = s.periods[s.active.weekly]; const id = p.id, end = p.endDay;
  P.recordEvent(s, { id: 'x', atMs: t, gameId: 'a', solved: true, durationMs: 0 });
  assert.equal(P.requestWeekStart(s, 2, t).ok, true); assert(p.endDay >= end + 7); assert.equal(s.active.weekly, id);
  assert.equal(P.requestWeekStart(s, 5, t).ok, true); assert.equal(s.pending, null); assert.equal(p.endDay, end); assert.equal(s.active.weekly, id);
  assert.equal(P.claim(s, 'daily_solved_1', t).ok, true);
});
test('Clock wound backwards does not reopen old periods or backfill rewards', () => {
  const s = P.freshState(); s.weekStart = 1;
  const day1 = at(2024, 9, 2, 10), day2 = at(2024, 9, 3, 10);
  const r1 = P.recordEvent(s, { id: 'one', atMs: day1, gameId: 'a', solved: true, durationMs: 0 });
  assert.equal(r1.countedKinds, 4); const dailyOld = s.active.daily;
  // simulate passed boundary then clock back: new day id was created, then stale event has old date.
  P.reconcile(s, day2); assert.notEqual(s.active.daily, dailyOld);
  const r = P.recordEvent(s, { id: 'back', atMs: day1 + 1, gameId: 'b', solved: true, durationMs: 0 });
  assert.equal(r.accepted, false); assert.equal(r.reason, 'stale-clock'); assert.equal(s.periods[dailyOld].counts.plays, 1);
  assert.equal(s.periods[s.active.weekly].counts.plays, 1); // stale event filtered even inside still-active week
  assert.equal(P.status(s, day2).find(x => x.taskId === 'daily_solved_1').value, 0);
  // A new unique event on current day counts normally again.
  assert.equal(P.recordEvent(s, { id: 'new', atMs: day2, gameId: 'b', solved: true, durationMs: 0 }).countedKinds, 4);
});
test('Clock jumps months/years forwards: materializes only current period, no synthetic old rewards', () => {
  const s = P.freshState(); s.weekStart = 1;
  P.reconcile(s, at(2024, 1, 1)); const oldW = s.active.weekly, oldM = s.active.monthly, oldY = s.active.yearly;
  P.reconcile(s, at(2027, 3, 17)); // Wednesday
  assert.notEqual(s.active.weekly, oldW); assert.notEqual(s.active.monthly, oldM); assert.notEqual(s.active.yearly, oldY);
  assert.equal(P.dayOfWeek(s.periods[s.active.weekly].startDay), 1);
  assert.equal(P.dayString(s.periods[s.active.monthly].startDay), '2027-03-01');
  assert.equal(P.dayString(s.periods[s.active.yearly].startDay), '2027-01-01');
  assert.equal(Object.keys(s.periods).length, 8); // 4 old + 4 current only
  assert.equal(P.claim(s, 'yearly_active_60', at(2027, 3, 17)).reason, 'not-completed');
});
test('Invalid inputs rejected explicitly; unknown task/not complete fail without receipt', () => {
  const s = P.freshState(); assert.throws(() => P.requestWeekStart(s, 7, at(2024, 1, 1)), /0\.\.6/);
  assert.throws(() => P.recordEvent(s, { atMs: at(2024, 1, 1), gameId: 'a' }), /event.id/);
  assert.equal(P.claim(s, 'nope', at(2024, 1, 1)).reason, 'unknown-task');
  assert.equal(P.claim(s, 'weekly_solved_10', at(2024, 1, 1)).reason, 'not-completed');
  assert.equal(Object.keys(s.claims).length, 0);
});
test('DST spring-forward/fall-back dates stay contiguous local civil days with no missing/duplicate date', () => {
  for (const [y, m, d] of [[2024, 3, 9], [2024, 3, 10], [2024, 3, 11], [2024, 11, 2], [2024, 11, 3], [2024, 11, 4]]) {
    // 01:30 is nonexistent on some spring days and repeated on some fall days; local civil-date API still maps both to the intended day.
    const t = new Date(y, m - 1, d, 1, 30, 0).getTime();
    const serial = P.localDay(t);
    assert.equal(ds(serial), `${y}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`);
    const s = P.freshState(); s.weekStart = 1;
    const r = P.recordEvent(s, { id: 'dst-' + ds(serial), atMs: new Date(y, m - 1, d, 12).getTime(), gameId: 'dst', solved: true, durationMs: 0 });
    assert.equal(r.accepted, true);
    const counts = s.periods[s.active.weekly].counts;
    assert.equal(counts.days.length, 1);
    assert.equal(counts.plays, 1);
  }
});
test('Reward wallet boundary: XP positive integer; cosmetics fixed catalog issue exactly one permanent receipt', () => {
  for (const t of P.TASKS) {
    if (t.reward.startsWith('xp:')) {
      const n = Number(t.reward.slice(3));
      assert(Number.isInteger(n) && n > 0, t.id);
    } else {
      assert(P.COLLECTIBLE_REWARDS.includes(t.reward), t.id);
      const s = P.freshState(); const now = at(2024, 10, 1, 12);
      P.reconcile(s, now);
      const p = s.periods[s.active[t.kind]];
      p.counts.plays = 1000; p.counts.solved = 1000; p.counts.ms = 1000000 * 60000;
      p.counts.games = ['a','b','c','d','e','f','g','h'];
      p.counts.days = Array.from({ length: 60 }, (_, i) => 'fixture-day-' + i);
      const r = P.claim(s, t.id, now);
      assert.equal(r.ok, true); assert.equal(r.receipt.reward, t.reward); assert.equal(Object.keys(s.claims).length, 1);
      const again = P.claim(s, t.id, now);
      assert.equal(again.ok, false); assert.equal(again.reason, 'already-claimed'); assert.equal(Object.keys(s.claims).length, 1);
    }
  }
  assert.equal(P.isSupportedReward('xp:0'), false); assert.equal(P.isSupportedReward('xp:1.5'), false);
  assert.equal(P.isSupportedReward('title:not_in_catalog'), false); assert.equal(P.isSupportedReward('badge:steady_week'), true);
});
console.log(`PERIODIC_RULES_ORACLE PASS ${passed}/${passed}; timezone=${Intl.DateTimeFormat().resolvedOptions().timeZone}`);
