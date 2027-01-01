/**
 * RC811 · 周期复盘（周 / 月 / 年回顾）纯计算层
 *
 * 奥森 2027-01-01 backlog A：「除了每日挑战/统计外，增加周复盘、月复盘、年复盘（回顾玩了哪些游戏、时长/局数/胜率/新解锁/亮点，可分享/可累计）。
 * 与现有统计、周期任务（日/周/月/年）、成就、风格包/皮肤兼容；本地离线、可复算。」
 *
 * 数据源：GameLog.recent(800)（每局 PlayRecord：结束时间戳 t / gameId / 难度 / 时长 ms / 得分 s / 是否通关 ok / 关卡 lv）——
 *   与 StatsTab 的「近 7 天」同一来源（LOG_WINDOW = GameLog KEEP_IN_MEM = 800），不新增任何存储、不联网。
 * 周首日：PeriodicTasks.weekStart()（0 周日 .. 6 周六，默认 1 周一）——与周期任务账本的有效周首日完全一致。
 * 自然日边界：与 PeriodicTasks 同构——用本地 civil 日期换算 UTC date-only serial，再做整数天算术（DST 不会多/少一小时）；
 *   范围时刻 = 该 civil 日期的本地零点 `new Date(y, m-1, d)`。
 * 周期：weekly = [weekStart, weekStart+7)；monthly = [当月1日, 下月1日)；yearly = [1月1日, 次年1月1日)。
 * 聚合：局数 plays / 通关 solved / 时长 ms / 活跃天数 activeDays / 不同游戏 distinctGames /
 *   本期首次出现的新游戏 newGames / 最高分 bestScore + 游戏 / 最常玩榜 games（局数降序→时长降序→id）/
 *   节奏桶 buckets（周=7 天、月=当月天数、年=12 个月）/ 上期对比 prevPlays, prevMs, prevSolved /
 *   导航 hasPrev（更早还有记录）、hasNext（不是当前期）、isCurrent。
 *
 * 内置 selfTest() 在 App 启动时由 EntryAbility 打印 RECAPTESTS（同 PERIODICTEST 套路）；独立规则预言机见 tools/recap_core.mjs。
 */
import { PlayRecord } from './GameLog';

export interface RecapGameItem {
  id: string;
  plays: number;
  solved: number;
  ms: number;
  best: number;
}

export interface RecapData {
  kind: string;
  key: string;
  startSerial: number;
  endSerial: number;
  startMs: number;
  endMs: number;
  startY: number;
  startM: number;
  startD: number;
  endY: number;
  endM: number;
  endD: number;
  plays: number;
  solved: number;
  ms: number;
  activeDays: number;
  totalDays: number;
  distinctGames: number;
  newGames: number;
  bestScore: number;
  bestScoreGame: string;
  bestBucket: number;
  buckets: number[];
  prevPlays: number;
  prevMs: number;
  prevSolved: number;
  games: RecapGameItem[];
  isCurrent: boolean;
  hasPrev: boolean;
  hasNext: boolean;
  earliestMs: number;
}

export class RecapStats {
  static readonly WEEKLY: string = 'weekly';
  static readonly MONTHLY: string = 'monthly';
  static readonly YEARLY: string = 'yearly';
  static readonly KINDS: string[] = ['weekly', 'monthly', 'yearly'];
  static readonly MS_DAY: number = 86400000;
  /** 最常玩榜最多显示几款 */
  static readonly TOP_GAMES: number = 6;

  /** 某时刻所在的本地 civil 日期 → date-only serial（自 1970-01-01 起的天数） */
  static daySerialFromMs(t: number): number {
    const d: Date = new Date(t);
    return Math.floor(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / RecapStats.MS_DAY);
  }

  /** serial → [年, 月 1..12, 日] */
  static civilOfSerial(serial: number): number[] {
    const d: Date = new Date(serial * RecapStats.MS_DAY);
    return [d.getUTCFullYear(), d.getUTCMonth() + 1, d.getUTCDate()];
  }

  /** civil 年月日 → serial */
  static serialOfDate(y: number, m: number, d: number): number {
    return Math.floor(Date.UTC(y, m - 1, d) / RecapStats.MS_DAY);
  }

  /** serial 对应本地零点的毫秒时间戳 */
  static midnightMs(serial: number): number {
    const c: number[] = RecapStats.civilOfSerial(serial);
    return new Date(c[0], c[1] - 1, c[2], 0, 0, 0, 0).getTime();
  }

  /** serial 的星期（0 周日 .. 6 周六；1970-01-01 是周四 = 4） */
  static weekdayOf(serial: number): number {
    return (((serial + 4) % 7) + 7) % 7;
  }

  /** 含 serial 的周期起始 serial */
  static startOfPeriod(kind: string, serial: number, weekStart: number): number {
    if (kind === RecapStats.WEEKLY) {
      const ws: number = ((weekStart % 7) + 7) % 7;
      const off: number = (RecapStats.weekdayOf(serial) - ws + 7) % 7;
      return serial - off;
    }
    const c: number[] = RecapStats.civilOfSerial(serial);
    if (kind === RecapStats.MONTHLY) {
      return RecapStats.serialOfDate(c[0], c[1], 1);
    }
    return RecapStats.serialOfDate(c[0], 1, 1);
  }

  /** 起始 serial 对应的周期结束（不含）serial */
  static endOfPeriod(kind: string, startSerial: number): number {
    if (kind === RecapStats.WEEKLY) {
      return startSerial + 7;
    }
    const c: number[] = RecapStats.civilOfSerial(startSerial);
    if (kind === RecapStats.MONTHLY) {
      let y: number = c[0];
      let m: number = c[1] + 1;
      if (m > 12) {
        m = 1;
        y = y + 1;
      }
      return RecapStats.serialOfDate(y, m, 1);
    }
    return RecapStats.serialOfDate(c[0] + 1, 1, 1);
  }

  /** 上一期（dir=-1）或下一期（dir=+1）的起始 serial */
  static shiftPeriod(kind: string, startSerial: number, dir: number): number {
    if (kind === RecapStats.WEEKLY) {
      return startSerial + dir * 7;
    }
    const c: number[] = RecapStats.civilOfSerial(startSerial);
    if (kind === RecapStats.MONTHLY) {
      let y: number = c[0];
      let m: number = c[1] + dir;
      while (m < 1) {
        m = m + 12;
        y = y - 1;
      }
      while (m > 12) {
        m = m - 12;
        y = y + 1;
      }
      return RecapStats.serialOfDate(y, m, 1);
    }
    return RecapStats.serialOfDate(c[0] + dir, 1, 1);
  }

  /** 周期唯一键：kind + 起始 civil 日期，例如 weekly:20261228 / monthly:20270101 / yearly:20270101 */
  static periodKey(kind: string, startSerial: number): string {
    const c: number[] = RecapStats.civilOfSerial(startSerial);
    const mm: string = c[1] < 10 ? '0' + String(c[1]) : String(c[1]);
    const dd: string = c[2] < 10 ? '0' + String(c[2]) : String(c[2]);
    return kind + ':' + String(c[0]) + mm + dd;
  }

  /** 该周期内当前应显示的默认起始 serial（含 nowMs 的周期） */
  static currentStart(kind: string, nowMs: number, weekStart: number): number {
    return RecapStats.startOfPeriod(kind, RecapStats.daySerialFromMs(nowMs), weekStart);
  }

  /** 聚合一个周期（records 传 GameLog.recent(800) 即可；函数不修改 records） */
  static build(kind: string, startSerial: number, nowMs: number, weekStart: number, records: PlayRecord[]): RecapData {
    const endSerial: number = RecapStats.endOfPeriod(kind, startSerial);
    const startMs: number = RecapStats.midnightMs(startSerial);
    const endMs: number = RecapStats.midnightMs(endSerial);
    const todaySerial: number = RecapStats.daySerialFromMs(nowMs);
    const curStart: number = RecapStats.startOfPeriod(kind, todaySerial, weekStart);
    const totalDays: number = endSerial - startSerial;
    const bucketCount: number = kind === RecapStats.YEARLY ? 12 : totalDays;
    const buckets: number[] = [];
    for (let i = 0; i < bucketCount; i++) {
      buckets.push(0);
    }
    const sc: number[] = RecapStats.civilOfSerial(startSerial);
    const ec: number[] = RecapStats.civilOfSerial(endSerial - 1);
    let plays: number = 0;
    let solved: number = 0;
    let totalMs: number = 0;
    let bestScore: number = 0;
    let bestScoreGame: string = '';
    let earliestMs: number = 0;
    const prevStart: number = RecapStats.shiftPeriod(kind, startSerial, -1);
    const prevStartMs: number = RecapStats.midnightMs(prevStart);
    let prevPlays: number = 0;
    let prevMs: number = 0;
    let prevSolved: number = 0;
    const firstSeen: Map<string, number> = new Map<string, number>();
    const daySeen: Map<number, number> = new Map<number, number>();
    const gameMap: Map<string, RecapGameItem> = new Map<string, RecapGameItem>();
    for (let i = 0; i < records.length; i++) {
      const r: PlayRecord = records[i];
      if (i === 0 || r.t < earliestMs) {
        earliestMs = r.t;
      }
      const fs: number | undefined = firstSeen.get(r.g);
      if (fs === undefined || r.t < fs) {
        firstSeen.set(r.g, r.t);
      }
      if (r.t >= prevStartMs && r.t < startMs) {
        prevPlays++;
        prevMs += r.ms;
        if (r.ok) {
          prevSolved++;
        }
      }
      if (r.t < startMs || r.t >= endMs) {
        continue;
      }
      plays++;
      totalMs += r.ms;
      if (r.ok) {
        solved++;
      }
      if (r.s > bestScore) {
        bestScore = r.s;
        bestScoreGame = r.g;
      }
      const serial: number = RecapStats.daySerialFromMs(r.t);
      daySeen.set(serial, 1);
      let bIdx: number = serial - startSerial;
      if (kind === RecapStats.YEARLY) {
        bIdx = RecapStats.civilOfSerial(serial)[1] - 1;
      }
      if (bIdx >= 0 && bIdx < bucketCount) {
        buckets[bIdx] = buckets[bIdx] + 1;
      }
      let it: RecapGameItem | undefined = gameMap.get(r.g);
      if (it === undefined) {
        it = { id: r.g, plays: 0, solved: 0, ms: 0, best: 0 };
        gameMap.set(r.g, it);
      }
      it.plays = it.plays + 1;
      it.ms = it.ms + r.ms;
      if (r.ok) {
        it.solved = it.solved + 1;
      }
      if (r.s > it.best) {
        it.best = r.s;
      }
    }
    let newGames: number = 0;
    const all: RecapGameItem[] = [];
    gameMap.forEach((it: RecapGameItem) => {
      all.push(it);
      const f0: number | undefined = firstSeen.get(it.id);
      if (f0 !== undefined && f0 >= startMs && f0 < endMs) {
        newGames++;
      }
    });
    all.sort((a: RecapGameItem, b: RecapGameItem): number => {
      if (a.plays !== b.plays) {
        return b.plays - a.plays;
      }
      if (a.ms !== b.ms) {
        return b.ms - a.ms;
      }
      if (a.id < b.id) {
        return -1;
      }
      return a.id > b.id ? 1 : 0;
    });
    const games: RecapGameItem[] = [];
    for (let i = 0; i < all.length && i < RecapStats.TOP_GAMES; i++) {
      games.push(all[i]);
    }
    let bestBucket: number = -1;
    let bestBucketPlays: number = 0;
    for (let i = 0; i < buckets.length; i++) {
      if (buckets[i] > bestBucketPlays) {
        bestBucketPlays = buckets[i];
        bestBucket = i;
      }
    }
    const data: RecapData = {
      kind: kind,
      key: RecapStats.periodKey(kind, startSerial),
      startSerial: startSerial,
      endSerial: endSerial,
      startMs: startMs,
      endMs: endMs,
      startY: sc[0],
      startM: sc[1],
      startD: sc[2],
      endY: ec[0],
      endM: ec[1],
      endD: ec[2],
      plays: plays,
      solved: solved,
      ms: totalMs,
      activeDays: daySeen.size,
      totalDays: totalDays,
      distinctGames: gameMap.size,
      newGames: newGames,
      bestScore: bestScore,
      bestScoreGame: bestScoreGame,
      bestBucket: bestBucket,
      buckets: buckets,
      prevPlays: prevPlays,
      prevMs: prevMs,
      prevSolved: prevSolved,
      games: games,
      isCurrent: startSerial === curStart,
      hasPrev: records.length > 0 && startMs > earliestMs,
      hasNext: startSerial < curStart,
      earliestMs: earliestMs
    };
    return data;
  }

  /** 纯逻辑自测（不读设备/不联网；启动时打印 RECAPTESTS）。返回 PASS x/y 或 FAIL x/y: 首个失败项 */
  static selfTest(): string {
    let pass: number = 0;
    let total: number = 0;
    let firstFail: string = '';
    const ok = (name: string, cond: boolean): void => {
      total++;
      if (cond) {
        pass++;
      } else if (firstFail.length === 0) {
        firstFail = name;
      }
    };
    const s2027 = RecapStats.serialOfDate(2027, 1, 1);
    ok('t01_week_mon', RecapStats.startOfPeriod('weekly', s2027, 1) === RecapStats.serialOfDate(2026, 12, 28));
    ok('t02_week_sun', RecapStats.startOfPeriod('weekly', s2027, 0) === RecapStats.serialOfDate(2026, 12, 27));
    let wsAll: boolean = true;
    for (let w = 0; w < 7; w++) {
      const ws: number = RecapStats.startOfPeriod('weekly', s2027, w);
      if (RecapStats.weekdayOf(ws) !== w || !(ws <= s2027 && s2027 < ws + 7) || RecapStats.endOfPeriod('weekly', ws) !== ws + 7) {
        wsAll = false;
      }
    }
    ok('t03_week_allstarts', wsAll);
    ok('t04_month_jan', RecapStats.endOfPeriod('monthly', RecapStats.serialOfDate(2027, 1, 1)) - RecapStats.serialOfDate(2027, 1, 1) === 31);
    ok('t05_month_feb2027', RecapStats.endOfPeriod('monthly', RecapStats.serialOfDate(2027, 2, 1)) === RecapStats.serialOfDate(2027, 3, 1));
    ok('t06_month_feb2028_leap', RecapStats.endOfPeriod('monthly', RecapStats.serialOfDate(2028, 2, 1)) - RecapStats.serialOfDate(2028, 2, 1) === 29);
    ok('t07_month_dec_crossyear', RecapStats.endOfPeriod('monthly', RecapStats.serialOfDate(2026, 12, 1)) === RecapStats.serialOfDate(2027, 1, 1));
    ok('t08_year_2027_365', RecapStats.endOfPeriod('yearly', RecapStats.serialOfDate(2027, 1, 1)) - RecapStats.serialOfDate(2027, 1, 1) === 365);
    ok('t09_year_2028_366', RecapStats.endOfPeriod('yearly', RecapStats.serialOfDate(2028, 1, 1)) - RecapStats.serialOfDate(2028, 1, 1) === 366);
    ok('t10_shift_month', RecapStats.shiftPeriod('monthly', RecapStats.serialOfDate(2027, 1, 1), -1) === RecapStats.serialOfDate(2026, 12, 1));
    ok('t11_shift_month_next', RecapStats.shiftPeriod('monthly', RecapStats.serialOfDate(2026, 12, 1), 1) === RecapStats.serialOfDate(2027, 1, 1));
    ok('t12_shift_year', RecapStats.shiftPeriod('yearly', s2027, -1) === RecapStats.serialOfDate(2026, 1, 1));
    ok('t13_shift_week', RecapStats.shiftPeriod('weekly', s2027, 1) === s2027 + 7);
    ok('t14_key', RecapStats.periodKey('weekly', RecapStats.serialOfDate(2026, 12, 28)) === 'weekly:20261228');
    ok('t15_roundtrip', RecapStats.serialOfDate(RecapStats.civilOfSerial(s2027)[0], RecapStats.civilOfSerial(s2027)[1], RecapStats.civilOfSerial(s2027)[2]) === s2027);
    // 合成记录：本周（2026-12-28 起）3 局 / 上周 1 局 / 下周 1 局
    const mon: number = RecapStats.serialOfDate(2026, 12, 28);
    const startMs: number = RecapStats.midnightMs(mon);
    const nowMs: number = new Date(2027, 0, 3, 15, 0, 0).getTime();
    const r1: PlayRecord = { t: RecapStats.midnightMs(mon), g: 'a', d: 0, ms: 60000, s: 100, ok: true, lv: 1 };
    const r2: PlayRecord = { t: nowMs, g: 'a', d: 0, ms: 120000, s: 300, ok: false, lv: 1 };
    const r3: PlayRecord = { t: RecapStats.midnightMs(mon + 2) + 3600000, g: 'b', d: 1, ms: 30000, s: 50, ok: true, lv: 2 };
    const r4: PlayRecord = { t: RecapStats.midnightMs(mon - 1) - 3600000, g: 'c', d: 0, ms: 90000, s: 10, ok: true, lv: 1 };
    const r5: PlayRecord = { t: RecapStats.midnightMs(mon + 7), g: 'd', d: 0, ms: 45000, s: 20, ok: true, lv: 1 };
    const recs: PlayRecord[] = [r4, r1, r3, r2, r5];
    const w: RecapData = RecapStats.build('weekly', mon, nowMs, 1, recs);
    ok('t16_w_plays', w.plays === 3 && w.solved === 2 && w.ms === 210000);
    ok('t17_w_days', w.activeDays === 3 && w.distinctGames === 2 && w.newGames === 2);
    ok('t18_w_buckets', w.buckets.length === 7 && w.buckets[0] === 1 && w.buckets[2] === 1 && w.buckets[6] === 1 && w.bestBucket === 0);
    ok('t19_w_best', w.bestScore === 300 && w.bestScoreGame === 'a');
    ok('t20_w_games', w.games.length === 2 && w.games[0].id === 'a' && w.games[0].plays === 2 && w.games[0].solved === 1 && w.games[0].best === 300 && w.games[1].id === 'b');
    ok('t21_w_prev', w.prevPlays === 1 && w.prevMs === 90000 && w.prevSolved === 1);
    ok('t22_w_nav', w.isCurrent && w.hasPrev && !w.hasNext && w.totalDays === 7);
    const pw: RecapData = RecapStats.build('weekly', mon - 7, nowMs, 1, recs);
    ok('t23_pw', pw.plays === 1 && pw.games[0].id === 'c' && !pw.isCurrent && !pw.hasPrev && pw.hasNext);
    const nw: RecapData = RecapStats.build('weekly', mon + 7, nowMs, 1, recs);
    ok('t24_nw', nw.plays === 1 && nw.games[0].id === 'd' && !nw.isCurrent && !nw.hasNext && nw.hasPrev);
    const mo: RecapData = RecapStats.build('monthly', RecapStats.serialOfDate(2027, 1, 1), nowMs, 1, recs);
    ok('t25_month', mo.plays === 2 && mo.solved === 1 && mo.totalDays === 31 && mo.buckets.length === 31 && mo.buckets[2] === 1 && mo.buckets[3] === 1 && mo.prevPlays === 3 && mo.isCurrent);
    const yr: RecapData = RecapStats.build('yearly', RecapStats.serialOfDate(2027, 1, 1), nowMs, 1, recs);
    ok('t26_year', yr.plays === 2 && yr.buckets.length === 12 && yr.buckets[0] === 2 && yr.prevPlays === 3 && yr.totalDays === 365 && yr.isCurrent);
    const empty: RecapData = RecapStats.build('weekly', mon, nowMs, 1, []);
    ok('t27_empty', empty.plays === 0 && empty.games.length === 0 && empty.bestBucket === -1 && !empty.hasPrev && !empty.hasNext && empty.isCurrent);
    if (firstFail.length > 0) {
      return 'RECAP_ARK_SELFTEST FAIL ' + pass + '/' + total + ' ' + firstFail;
    }
    return 'RECAP_ARK_SELFTEST PASS ' + pass + '/' + total;
  }
}
