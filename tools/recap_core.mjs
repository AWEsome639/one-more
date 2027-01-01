// RC811 · 周期复盘规则预言机（与 core/RecapStats.ets 同构的独立实现 + 断言）
// 运行：node tools/recap_core.mjs   → 末行 RECAP_SELFTEST PASS n/n
const MS_DAY = 86400000;
const KINDS = ['weekly', 'monthly', 'yearly'];
const daySerialFromMs = (t) => { const d = new Date(t); return Math.floor(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / MS_DAY); };
const civilOfSerial = (s) => { const d = new Date(s * MS_DAY); return [d.getUTCFullYear(), d.getUTCMonth() + 1, d.getUTCDate()]; };
const serialOfDate = (y, m, d) => Math.floor(Date.UTC(y, m - 1, d) / MS_DAY);
const midnightMs = (s) => { const c = civilOfSerial(s); return new Date(c[0], c[1] - 1, c[2], 0, 0, 0, 0).getTime(); };
const weekdayOf = (s) => (((s + 4) % 7) + 7) % 7;
function startOfPeriod(kind, serial, weekStart) {
  if (kind === 'weekly') { const ws = ((weekStart % 7) + 7) % 7; return serial - ((weekdayOf(serial) - ws + 7) % 7); }
  const c = civilOfSerial(serial);
  if (kind === 'monthly') return serialOfDate(c[0], c[1], 1);
  return serialOfDate(c[0], 1, 1);
}
function endOfPeriod(kind, startSerial) {
  if (kind === 'weekly') return startSerial + 7;
  const c = civilOfSerial(startSerial);
  if (kind === 'monthly') { let y = c[0], m = c[1] + 1; if (m > 12) { m = 1; y++; } return serialOfDate(y, m, 1); }
  return serialOfDate(c[0] + 1, 1, 1);
}
function shiftPeriod(kind, startSerial, dir) {
  if (kind === 'weekly') return startSerial + dir * 7;
  const c = civilOfSerial(startSerial);
  if (kind === 'monthly') { let y = c[0], m = c[1] + dir; while (m < 1) { m += 12; y--; } while (m > 12) { m -= 12; y++; } return serialOfDate(y, m, 1); }
  return serialOfDate(c[0] + dir, 1, 1);
}
const periodKey = (kind, s) => { const c = civilOfSerial(s); return kind + ':' + c[0] + String(c[1]).padStart(2, '0') + String(c[2]).padStart(2, '0'); };
function build(kind, startSerial, nowMs, weekStart, records) {
  const endSerial = endOfPeriod(kind, startSerial);
  const startMs = midnightMs(startSerial), endMs = midnightMs(endSerial);
  const todaySerial = daySerialFromMs(nowMs);
  const curStart = startOfPeriod(kind, todaySerial, weekStart);
  const totalDays = endSerial - startSerial;
  const bucketCount = kind === 'yearly' ? 12 : totalDays;
  const buckets = new Array(bucketCount).fill(0);
  const sc = civilOfSerial(startSerial), ec = civilOfSerial(endSerial - 1);
  const prevStartMs = midnightMs(shiftPeriod(kind, startSerial, -1));
  let plays = 0, solved = 0, ms = 0, bestScore = 0, bestScoreGame = '', earliestMs = 0;
  let prevPlays = 0, prevMs = 0, prevSolved = 0;
  const firstSeen = new Map(), daySeen = new Set(), gameMap = new Map();
  for (let i = 0; i < records.length; i++) {
    const r = records[i];
    if (i === 0 || r.t < earliestMs) earliestMs = r.t;
    if (!firstSeen.has(r.g) || r.t < firstSeen.get(r.g)) firstSeen.set(r.g, r.t);
    if (r.t >= prevStartMs && r.t < startMs) { prevPlays++; prevMs += r.ms; if (r.ok) prevSolved++; }
    if (r.t < startMs || r.t >= endMs) continue;
    plays++; ms += r.ms; if (r.ok) solved++;
    if (r.s > bestScore) { bestScore = r.s; bestScoreGame = r.g; }
    const serial = daySerialFromMs(r.t);
    daySeen.add(serial);
    let bIdx = serial - startSerial; if (kind === 'yearly') bIdx = civilOfSerial(serial)[1] - 1;
    if (bIdx >= 0 && bIdx < bucketCount) buckets[bIdx]++;
    let it = gameMap.get(r.g); if (!it) { it = { id: r.g, plays: 0, solved: 0, ms: 0, best: 0 }; gameMap.set(r.g, it); }
    it.plays++; it.ms += r.ms; if (r.ok) it.solved++; if (r.s > it.best) it.best = r.s;
  }
  let newGames = 0; const all = [];
  for (const it of gameMap.values()) { all.push(it); const f0 = firstSeen.get(it.id); if (f0 !== undefined && f0 >= startMs && f0 < endMs) newGames++; }
  all.sort((a, b) => a.plays !== b.plays ? b.plays - a.plays : (a.ms !== b.ms ? b.ms - a.ms : (a.id < b.id ? -1 : a.id > b.id ? 1 : 0)));
  let bestBucket = -1, bestBucketPlays = 0;
  for (let i = 0; i < buckets.length; i++) if (buckets[i] > bestBucketPlays) { bestBucketPlays = buckets[i]; bestBucket = i; }
  return { kind, key: periodKey(kind, startSerial), startSerial, endSerial, startMs, endMs, startY: sc[0], startM: sc[1], startD: sc[2], endY: ec[0], endM: ec[1], endD: ec[2], plays, solved, ms, activeDays: daySeen.size, totalDays, distinctGames: gameMap.size, newGames, bestScore, bestScoreGame, bestBucket, buckets, prevPlays, prevMs, prevSolved, games: all.slice(0, 6), isCurrent: startSerial === curStart, hasPrev: records.length > 0 && startMs > earliestMs, hasNext: startSerial < curStart, earliestMs };
}

// ── 断言 ──
let pass = 0, total = 0, firstFail = '';
const ok = (name, cond) => { total++; if (cond) pass++; else if (!firstFail) firstFail = name + ' :: expected true'; };
const eq = (name, a, b) => { total++; if (JSON.stringify(a) === JSON.stringify(b)) pass++; else if (!firstFail) firstFail = name + ' :: got ' + JSON.stringify(a) + ' want ' + JSON.stringify(b); };
const s = (y, m, d) => serialOfDate(y, m, d);
// T1 七种周首日：起始星期=设置值、包含当日、长度 7、相邻期不重叠
let allWeek = true;
for (let ws = 0; ws < 7; ws++) {
  for (const probe of [s(2027, 1, 1), s(2024, 2, 29), s(2026, 12, 31), s(2028, 1, 1), s(2026, 3, 8), s(2026, 11, 1)]) {
    const st = startOfPeriod('weekly', probe, ws);
    if (weekdayOf(st) !== ws || !(st <= probe && probe < st + 7) || endOfPeriod('weekly', st) !== st + 7) allWeek = false;
    if (startOfPeriod('weekly', st - 1, ws) !== st - 7) allWeek = false;
    if (startOfPeriod('weekly', st + 7, ws) !== st + 7) allWeek = false;
  }
}
ok('T1 seven week starts closed', allWeek);
eq('T2 2027-01-01 Monday-start', periodKey('weekly', startOfPeriod('weekly', s(2027, 1, 1), 1)), 'weekly:20261228');
eq('T3 2027-01-01 Sunday-start', periodKey('weekly', startOfPeriod('weekly', s(2027, 1, 1), 0)), 'weekly:20261227');
eq('T4 2027-01-01 Saturday-start', periodKey('weekly', startOfPeriod('weekly', s(2027, 1, 1), 6)), 'weekly:20261226');
// T5 月份长度：28/29/30/31 + 跨年
const monthLens = { '2027-01': 31, '2027-02': 28, '2028-02': 29, '2026-02': 28, '2026-04': 30, '2026-12': 31, '2028-12': 31 };
let mlOk = true;
for (const k of Object.keys(monthLens)) { const [y, m] = k.split('-').map(Number); const st = s(y, m, 1); if (endOfPeriod('monthly', st) - st !== monthLens[k]) mlOk = false; }
ok('T5 month lengths incl leap', mlOk);
eq('T6 Feb 2027 end', civilOfSerial(endOfPeriod('monthly', s(2027, 2, 1))), [2027, 3, 1]);
eq('T7 Dec 2026 end', civilOfSerial(endOfPeriod('monthly', s(2026, 12, 1))), [2027, 1, 1]);
eq('T8 Feb 2028 end', civilOfSerial(endOfPeriod('monthly', s(2028, 2, 1))), [2028, 3, 1]);
// T9 年份长度 365/366 + 世纪闰年规则（2000 闰、2100 不闰）
eq('T9 year 2027', endOfPeriod('yearly', s(2027, 1, 1)) - s(2027, 1, 1), 365);
eq('T10 year 2028', endOfPeriod('yearly', s(2028, 1, 1)) - s(2028, 1, 1), 366);
eq('T11 year 2100 not leap', endOfPeriod('yearly', s(2100, 1, 1)) - s(2100, 1, 1), 365);
eq('T12 year 2000 leap', endOfPeriod('yearly', s(2000, 1, 1)) - s(2000, 1, 1), 366);
// T13 导航与边界
eq('T13 month prev', civilOfSerial(shiftPeriod('monthly', s(2027, 1, 1), -1)), [2026, 12, 1]);
eq('T14 month next', civilOfSerial(shiftPeriod('monthly', s(2026, 12, 1), 1)), [2027, 1, 1]);
eq('T15 month roundtrip 12 steps', shiftPeriod('monthly', shiftPeriod('monthly', s(2027, 3, 1), -12), 12), s(2027, 3, 1));
eq('T16 year shift', civilOfSerial(shiftPeriod('yearly', s(2027, 1, 1), -1)), [2026, 1, 1]);
eq('T17 week shift', shiftPeriod('weekly', s(2027, 1, 1), -1), s(2027, 1, 1) - 7);
// T18 合成数据聚合（周一为周首日；2026-12-28 那周）
const mon = s(2026, 12, 28);
const nowMs = new Date(2027, 0, 3, 15, 0, 0).getTime();
const mk = (t, g, ms, sc, ok2) => ({ t, g, d: 0, ms, s: sc, ok: ok2, lv: 1 });
const r1 = mk(midnightMs(mon), 'a', 60000, 100, true); // 恰好起始边界 → 计入
const r2 = mk(nowMs, 'a', 120000, 300, false);
const r3 = mk(midnightMs(mon + 2) + 3600000, 'b', 30000, 50, true);
const r4 = mk(midnightMs(mon) - 1, 'c', 90000, 10, true); // 起始前 1ms → 上期
const r5 = mk(midnightMs(mon + 7), 'd', 45000, 20, true); // 结束边界 → 不计入本期
const recs = [r4, r1, r3, r2, r5];
const w = build('weekly', mon, nowMs, 1, recs);
eq('T18 week plays/solved/ms', [w.plays, w.solved, w.ms], [3, 2, 210000]);
eq('T19 week days/distinct/new', [w.activeDays, w.distinctGames, w.newGames], [3, 2, 2]);
eq('T20 week buckets', w.buckets, [1, 0, 1, 0, 0, 0, 1]);
eq('T21 week best', [w.bestScore, w.bestScoreGame, w.bestBucket], [300, 'a', 0]);
eq('T22 week top games', w.games.map(g => [g.id, g.plays, g.solved, g.ms, g.best]), [['a', 2, 1, 180000, 300], ['b', 1, 1, 30000, 50]]);
eq('T23 week prev', [w.prevPlays, w.prevMs, w.prevSolved], [1, 90000, 1]);
eq('T24 week nav', [w.isCurrent, w.hasPrev, w.hasNext, w.totalDays], [true, true, false, 7]);
eq('T25 week key', w.key, 'weekly:20261228');
const pw = build('weekly', mon - 7, nowMs, 1, recs);
eq('T26 prev week', [pw.plays, pw.games[0].id, pw.isCurrent, pw.hasPrev, pw.hasNext], [1, 'c', false, false, true]);
const nw = build('weekly', mon + 7, nowMs, 1, recs);
eq('T27 next week', [nw.plays, nw.games[0].id, nw.isCurrent, nw.hasNext, nw.hasPrev], [1, 'd', false, false, true]);
// T28 切换周首日：同一批记录在不同周首日下落入不同周（周日首日：2026-12-27 起）
const wSun = build('weekly', startOfPeriod('weekly', s(2027, 1, 1), 0), nowMs, 0, recs);
// 周日首日：2026-12-27（周日）~ 2027-01-02（周六）→ r4/r1/r3 三局在周内，r2 是 1/3 周日属于下一周
eq('T28 sunday-start week', [wSun.key, wSun.plays, wSun.hasPrev, wSun.buckets[0], wSun.buckets[6]], ['weekly:20261227', 3, false, 1, 0]);// T29 月视图：1 月 2027 含 r1/r2/r3（r1 2026-12-28 是 12 月，不计入 1 月！）→ 实际 1 月只有 r2（2027-01-03）
const mo = build('monthly', s(2027, 1, 1), nowMs, 1, recs);
eq('T29 month jan2027', [mo.plays, mo.buckets.length, mo.buckets[2], mo.buckets[3], mo.prevPlays, mo.totalDays, mo.isCurrent], [2, 31, 1, 1, 3, 31, true]);
// T30 月视图 2026-12：r1/r3/r4 在 12 月（r5 为 2027-01-04 不计）
const mo12 = build('monthly', s(2026, 12, 1), nowMs, 1, recs);
eq('T30 month dec2026', [mo12.plays, mo12.solved, mo12.buckets[26], mo12.buckets[27], mo12.buckets[29], mo12.buckets[0], mo12.hasNext, mo12.isCurrent], [3, 3, 1, 1, 1, 0, true, false]);
// T31 年视图
const yr = build('yearly', s(2027, 1, 1), nowMs, 1, recs);
eq('T31 year 2027', [yr.plays, yr.buckets.length, yr.buckets[0], yr.prevPlays, yr.totalDays, yr.isCurrent], [2, 12, 2, 3, 365, true]);
const yr26 = build('yearly', s(2026, 1, 1), nowMs, 1, recs);
eq('T32 year 2026', [yr26.plays, yr26.games.length, yr26.hasNext, yr26.isCurrent], [3, 3, true, false]);
// T33 空记录
const empty = build('weekly', mon, nowMs, 1, []);
eq('T33 empty', [empty.plays, empty.games.length, empty.bestBucket, empty.hasPrev, empty.hasNext, empty.isCurrent, empty.activeDays], [0, 0, -1, false, false, true, 0]);
// T34 榜单上限 6 + 并列按 ms 再按 id
const many = [];
for (let i = 0; i < 8; i++) many.push(mk(new Date(2027, 0, 2, 10, i, 0).getTime(), 'g' + i, (i === 3 || i === 4) ? 5000 : 1000 + i, 10 + i, true));
many.push(mk(new Date(2027, 0, 2, 11, 0, 0).getTime(), 'g3', 1000, 99, false));
const top = build('weekly', mon, nowMs, 1, many);
eq('T34 top6 + tiebreak', [top.games.length, top.games[0].id, top.games[1].id, top.games[2].id, top.games[0].plays, top.games[0].best], [6, 'g3', 'g4', 'g7', 2, 99]);
// T35 跨年周：2026-12-28 ~ 2027-01-03（周首日周一）整周都在一个周里；年视图把 12/28-12/31 留 2026、1/1-1/3 归 2027
eq('T35 cross-year week', periodKey('weekly', startOfPeriod('weekly', s(2027, 1, 3), 1)), 'weekly:20261228');
eq('T36 cross-year year split', [build('yearly', s(2026, 1, 1), nowMs, 1, [mk(new Date(2026, 11, 31, 23, 0, 0).getTime(), 'x', 1000, 1, true), mk(new Date(2027, 0, 1, 0, 1, 0).getTime(), 'x', 2000, 2, true)]).plays, build('yearly', s(2027, 1, 1), nowMs, 1, [mk(new Date(2026, 11, 31, 23, 0, 0).getTime(), 'x', 1000, 1, true), mk(new Date(2027, 0, 1, 0, 1, 0).getTime(), 'x', 2000, 2, true)]).plays], [1, 1]);

if (firstFail) { console.log('RECAP_SELFTEST FAIL ' + pass + '/' + total + ' ' + firstFail); process.exit(1); }
console.log('RECAP_SELFTEST PASS ' + pass + '/' + total);
