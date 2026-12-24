/**
 * RC1686 / RC684 periodic-task ledger — product persistence + settlement recorder slice.
 * Rules oracle: tools/periodic_core.mjs (15 groups × five timezones).
 * STATUS: RC689 all 12 tasks： XP grants via ProgressStore.claimPeriodicXp；
 * fixed badge/decor/title catalog ownership via ProgressStore.claimPeriodicCollectible；
 * each grant is one permanent ledger receipt, and unknown rewards are rejected before receipt.
 *
 * Calendar: "today" comes from the device's local civil date; inclusive/exclusive bounds use
 * UTC date-only serials, so DST changes never add or remove an hour from a period.
 * Week starts: 0 Sunday .. 6 Saturday (JS getDay), default 1 Monday.
 * Changing week start is pending: the active weekly id stays, its end is only LENGTHENED to
 * the first chosen weekday >= original end + 7 days. No early reset, overlap or shortened period.
 */
import { preferences } from '@kit.ArkData';

export const PERIODIC_DAY_MS: number = 86400000;
export const PERIODIC_MAX_SESSION_MS: number = 4 * 60 * 60 * 1000;
export const PERIODIC_STORE_KEY: string = 'periodicLedgerV1';

export interface PeriodicCounts {
  plays: number;
  solved: number;
  ms: number;
  games: string[];
  days: string[];
}

export interface PeriodicPeriod {
  id: string;
  kind: string;
  startDay: number;
  endDay: number;
  counts: PeriodicCounts;
}

export interface PeriodicPending {
  weekStart: number;
  baseEndDay: number;
  effectiveDay: number;
}

export interface PeriodicReceipt {
  key: string;
  taskId: string;
  periodId: string;
  kind: string;
  reward: string;
  claimedAtMs: number;
}

export interface PeriodicState {
  version: number;
  weekStart: number;
  pending: PeriodicPending | null;
  equippedTitle: string;
  maxSeenDay: number;
  periods: Record<string, PeriodicPeriod>;
  active: Record<string, string>;
  claims: Record<string, PeriodicReceipt>;
  seenEvents: Record<string, boolean>;
}

export interface PeriodicTaskDef {
  id: string;
  kind: string;
  metric: string;
  target: number;
  reward: string;
}

export interface PeriodicTaskStatus {
  taskId: string;
  kind: string;
  periodId: string;
  periodStart: string;
  periodEndExclusive: string;
  value: number;
  target: number;
  completed: boolean;
  claimed: boolean;
  claimable: boolean;
  reward: string;
  claimKey: string;
}

export interface PeriodicClaimResult {
  ok: boolean;
  reason: string;
  receipt: PeriodicReceipt | null;
  info: PeriodicTaskStatus | null;
}

export interface PeriodicWeekRequest {
  ok: boolean;
  reason: string;
  cancelled: boolean;
  effectiveDay: string;
}

export interface PeriodicEventResult {
  accepted: boolean;
  reason: string;
  countedKinds: number;
}

const PERIODIC_KINDS: string[] = ['daily', 'weekly', 'monthly', 'yearly'];
/** RC689: closed collectible catalog. Ownership is the permanent receipt in the periodic ledger. */
export const PERIODIC_COLLECTIBLES: string[] = [
  'badge:steady_week', 'badge:monthly_focus', 'badge:year_star',
  'decor:sprout_pot', 'decor:year_lantern',
  'title:curious', 'title:persistent'
];
const PERIODIC_TASKS: PeriodicTaskDef[] = [
  { id: 'daily_play_1', kind: 'daily', metric: 'plays', target: 1, reward: 'xp:10' },
  { id: 'daily_solved_1', kind: 'daily', metric: 'solved', target: 1, reward: 'xp:12' },
  { id: 'weekly_active_5', kind: 'weekly', metric: 'activeDays', target: 5, reward: 'badge:steady_week' },
  { id: 'weekly_distinct_4', kind: 'weekly', metric: 'distinctGames', target: 4, reward: 'xp:40' },
  { id: 'weekly_solved_10', kind: 'weekly', metric: 'solved', target: 10, reward: 'decor:sprout_pot' },
  { id: 'monthly_minutes_120', kind: 'monthly', metric: 'minutes', target: 120, reward: 'badge:monthly_focus' },
  { id: 'monthly_distinct_6', kind: 'monthly', metric: 'distinctGames', target: 6, reward: 'title:curious' },
  { id: 'monthly_solved_20', kind: 'monthly', metric: 'solved', target: 20, reward: 'xp:150' },
  { id: 'yearly_active_60', kind: 'yearly', metric: 'activeDays', target: 60, reward: 'title:persistent' },
  { id: 'yearly_minutes_1200', kind: 'yearly', metric: 'minutes', target: 1200, reward: 'decor:year_lantern' },
  { id: 'yearly_solved_120', kind: 'yearly', metric: 'solved', target: 120, reward: 'badge:year_star' },
  { id: 'yearly_active_30', kind: 'yearly', metric: 'activeDays', target: 30, reward: 'xp:600' }
];

export class PeriodicTasks {
  private static pref: preferences.Preferences | null = null;
  private static state: PeriodicState = PeriodicTasks.fresh();
  private static loaded: boolean = false;

  static fresh(): PeriodicState {
    return {
      version: 1, weekStart: 1, pending: null, equippedTitle: '', maxSeenDay: -1,
      periods: {}, active: {}, claims: {}, seenEvents: {}
    };
  }

  /** Called by ProgressStore.init with the existing progress preferences handle. Never throws on bad/missing data. */
  static attach(pref: preferences.Preferences | null): void {
    PeriodicTasks.pref = pref;
    PeriodicTasks.load();
  }

  private static load(): void {
    PeriodicTasks.state = PeriodicTasks.fresh();
    PeriodicTasks.loaded = true;
    const pr: preferences.Preferences | null = PeriodicTasks.pref;
    if (pr === null) {
      return;
    }
    try {
      const raw: string = (pr.getSync(PERIODIC_STORE_KEY, '') as string) ?? '';
      if (raw.length > 0) {
        const parsed: PeriodicState = PeriodicTasks.deserialize(raw);
        PeriodicTasks.state = parsed;
      }
    } catch (e) {
      PeriodicTasks.state = PeriodicTasks.fresh();
    }
  }

  private static persist(): void {
    const pr: preferences.Preferences | null = PeriodicTasks.pref;
    if (pr === null || !PeriodicTasks.loaded) {
      return;
    }
    try {
      pr.putSync(PERIODIC_STORE_KEY, JSON.stringify(PeriodicTasks.state));
      // ProgressStore.finishGame batches and flushes; direct preference calls also flush below.
      pr.flush();
    } catch (e) {
      // Storage full: keep memory state for this session, never crash settlement.
    }
  }

  /** Progress reset clears preferences; drop the in-memory ledger too so stale state cannot resurrect. */
  static resetForProgressReset(): void {
    PeriodicTasks.state = PeriodicTasks.fresh();
    PeriodicTasks.loaded = PeriodicTasks.pref !== null;
  }

  static deserialize(raw: string): PeriodicState {
    try {
      const parsed: PeriodicState = JSON.parse(raw) as PeriodicState;
      if (parsed === null || parsed.version !== 1 || parsed.periods === null || parsed.active === null ||
          parsed.claims === null || parsed.seenEvents === null) {
        return PeriodicTasks.fresh();
      }
      if (!Number.isInteger(parsed.weekStart) || parsed.weekStart < 0 || parsed.weekStart > 6) {
        return PeriodicTasks.fresh();
      }
      if (!Number.isInteger(parsed.maxSeenDay)) {
        parsed.maxSeenDay = -1;
      }
      // RC690: additive field; old RC689 ledgers without it load unequipped, never lose receipts.
      if (typeof parsed.equippedTitle !== 'string') {
        parsed.equippedTitle = '';
      }
      return parsed;
    } catch (e) {
      return PeriodicTasks.fresh();
    }
  }

  static serialize(): string {
    return JSON.stringify(PeriodicTasks.state);
  }

  private static localDay(nowMs: number): number {
    const d: Date = new Date(nowMs);
    return Math.floor(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / PERIODIC_DAY_MS);
  }

  static dayString(day: number): string {
    return new Date(day * PERIODIC_DAY_MS).toISOString().substring(0, 10);
  }

  private static dayOfWeek(day: number): number {
    return new Date(day * PERIODIC_DAY_MS).getUTCDay();
  }

  private static monthStart(year: number, monthIndex: number): number {
    return Math.floor(Date.UTC(year, monthIndex, 1) / PERIODIC_DAY_MS);
  }

  private static alignedWeekStart(day: number, weekStart: number): number {
    return day - ((PeriodicTasks.dayOfWeek(day) - weekStart + 7) % 7);
  }

  private static nextBoundary(day: number, weekday: number): number {
    return day + ((weekday - PeriodicTasks.dayOfWeek(day) + 7) % 7);
  }

  private static naturalBounds(kind: string, day: number): number[] {
    if (kind === 'daily') {
      return [day, day + 1];
    }
    const d: Date = new Date(day * PERIODIC_DAY_MS);
    if (kind === 'monthly') {
      const y: number = d.getUTCFullYear();
      const m: number = d.getUTCMonth();
      return [PeriodicTasks.monthStart(y, m), PeriodicTasks.monthStart(y, m + 1)];
    }
    const y: number = d.getUTCFullYear();
    return [PeriodicTasks.monthStart(y, 0), PeriodicTasks.monthStart(y + 1, 0)];
  }

  private static newPeriod(kind: string, startDay: number, endDay: number): PeriodicPeriod {
    return {
      id: kind + ':' + PeriodicTasks.dayString(startDay), kind: kind,
      startDay: startDay, endDay: endDay,
      counts: { plays: 0, solved: 0, ms: 0, games: [], days: [] }
    };
  }

  private static installPeriod(kind: string, startDay: number, endDay: number): PeriodicPeriod {
    const p: PeriodicPeriod = PeriodicTasks.newPeriod(kind, startDay, endDay);
    PeriodicTasks.state.periods[p.id] = p;
    PeriodicTasks.state.active[kind] = p.id;
    return p;
  }

  /** Lazy boundary reconciliation. Never reopens a retired period or backfills skipped ones. */
  private static reconcile(nowMs: number): void {
    const s: PeriodicState = PeriodicTasks.state;
    const today: number = PeriodicTasks.localDay(nowMs);
    if (today > s.maxSeenDay) {
      s.maxSeenDay = today;
    }
    for (let i = 0; i < PERIODIC_KINDS.length; i++) {
      const kind: string = PERIODIC_KINDS[i];
      const activeId: string | undefined = s.active[kind];
      let cur: PeriodicPeriod | null = null;
      if (activeId !== undefined && s.periods[activeId] !== undefined) {
        cur = s.periods[activeId];
      }
      if (kind !== 'weekly') {
        if (cur !== null && today >= cur.startDay && today < cur.endDay) {
          continue;
        }
        if (cur !== null && today < cur.startDay) {
          continue;
        }
        const b: number[] = PeriodicTasks.naturalBounds(kind, today);
        PeriodicTasks.installPeriod(kind, b[0], b[1]);
        continue;
      }
      if (cur === null) {
        if (s.pending !== null) {
          s.weekStart = s.pending.weekStart;
          s.pending = null;
        }
        const ws: number = s.weekStart;
        const start: number = PeriodicTasks.alignedWeekStart(today, ws);
        PeriodicTasks.installPeriod('weekly', start, start + 7);
        continue;
      }
      if (s.pending !== null) {
        const pend: PeriodicPending = s.pending;
        if (today < pend.effectiveDay) {
          cur.endDay = pend.effectiveDay;
          continue;
        }
        s.weekStart = pend.weekStart;
        s.pending = null;
        const start: number = PeriodicTasks.alignedWeekStart(today, pend.weekStart);
        PeriodicTasks.installPeriod('weekly', start, start + 7);
        continue;
      }
      if (today >= cur.startDay && today < cur.endDay) {
        continue;
      }
      if (today < cur.startDay) {
        continue;
      }
      const start: number = PeriodicTasks.alignedWeekStart(today, s.weekStart);
      PeriodicTasks.installPeriod('weekly', start, start + 7);
    }
  }

  private static countedIn(p: PeriodicPeriod, day: number): boolean {
    return day >= p.startDay && day < p.endDay;
  }

  /**
   * Called once per real ProgressStore.finishGame settlement (win or loss). eventId must be unique
   * for that settlement. Returns false without counting if duplicate/stale or not attached.
   */
  static recordSettlement(eventId: string, gameId: string, solved: boolean, durationMs: number, atMs: number): boolean {
    if (!PeriodicTasks.loaded || eventId.length === 0 || !Number.isFinite(atMs)) {
      return false;
    }
    const s: PeriodicState = PeriodicTasks.state;
    PeriodicTasks.reconcile(atMs);
    if (s.seenEvents[eventId] === true) {
      return false;
    }
    s.seenEvents[eventId] = true;
    const day: number = PeriodicTasks.localDay(atMs);
    if (day < s.maxSeenDay) {
      PeriodicTasks.persist(); // remember duplicate/stale event id, never count it
      return false;
    }
    let duration: number = 0;
    if (Number.isFinite(durationMs) && durationMs > 0) {
      duration = Math.min(PERIODIC_MAX_SESSION_MS, durationMs);
    }
    for (let i = 0; i < PERIODIC_KINDS.length; i++) {
      const p: PeriodicPeriod = s.periods[s.active[PERIODIC_KINDS[i]]];
      if (!PeriodicTasks.countedIn(p, day)) {
        continue;
      }
      p.counts.plays += 1;
      if (solved) {
        p.counts.solved += 1;
      }
      p.counts.ms += duration;
      if (gameId.length > 0 && !p.counts.games.includes(gameId)) {
        p.counts.games.push(gameId);
      }
      const ds: string = PeriodicTasks.dayString(day);
      if (!p.counts.days.includes(ds)) {
        p.counts.days.push(ds);
      }
    }
    PeriodicTasks.persist();
    return true;
  }

  private static metricValue(p: PeriodicPeriod, metric: string): number {
    if (metric === 'plays') { return p.counts.plays; }
    if (metric === 'solved') { return p.counts.solved; }
    if (metric === 'minutes') { return Math.floor(p.counts.ms / 60000); }
    if (metric === 'distinctGames') { return p.counts.games.length; }
    if (metric === 'activeDays') { return p.counts.days.length; }
    return 0;
  }

  private static findTask(taskId: string): PeriodicTaskDef | null {
    for (let i = 0; i < PERIODIC_TASKS.length; i++) {
      if (PERIODIC_TASKS[i].id === taskId) {
        return PERIODIC_TASKS[i];
      }
    }
    return null;
  }

  private static inspect(task: PeriodicTaskDef, nowMs: number): PeriodicTaskStatus {
    PeriodicTasks.reconcile(nowMs);
    const s: PeriodicState = PeriodicTasks.state;
    const p: PeriodicPeriod = s.periods[s.active[task.kind]];
    const key: string = p.id + '|' + task.id;
    const claimed: boolean = s.claims[key] !== undefined;
    const value: number = PeriodicTasks.metricValue(p, task.metric);
    const completed: boolean = value >= task.target;
    return {
      taskId: task.id, kind: task.kind, periodId: p.id,
      periodStart: PeriodicTasks.dayString(p.startDay), periodEndExclusive: PeriodicTasks.dayString(p.endDay),
      value: value, target: task.target, completed: completed, claimed: claimed,
      claimable: completed && !claimed, reward: task.reward, claimKey: key
    };
  }

  static status(nowMs: number): PeriodicTaskStatus[] {
    const out: PeriodicTaskStatus[] = [];
    for (let i = 0; i < PERIODIC_TASKS.length; i++) {
      out.push(PeriodicTasks.inspect(PERIODIC_TASKS[i], nowMs));
    }
    return out;
  }

  static rewardOf(taskId: string): string {
    const task: PeriodicTaskDef | null = PeriodicTasks.findTask(taskId);
    return task === null ? '' : task.reward;
  }

  /** RC689: only positive integer XP or a listed collectible may be consumed into a receipt. */
  static isSupportedReward(reward: string): boolean {
    if (reward.startsWith('xp:')) {
      const amount: number = Number(reward.substring(3));
      return Number.isInteger(amount) && amount > 0;
    }
    return PERIODIC_COLLECTIBLES.indexOf(reward) >= 0;
  }

  /**
   * RC705：已领取收藏的只读投影。按固定收藏目录顺序扫描永久回执，同一奖励跨周期重复领取也只列一次。
   * 不创建/不消费回执、不发奖、不改Equip、不持久化；空回执返回空列表，供收藏柜纯展示。
   */
  static ownedCollectibles(): string[] {
    const out: string[] = [];
    const keys: string[] = Object.keys(PeriodicTasks.state.claims);
    for (let i = 0; i < PERIODIC_COLLECTIBLES.length; i++) {
      const reward: string = PERIODIC_COLLECTIBLES[i];
      for (let k = 0; k < keys.length; k++) {
        if (PeriodicTasks.state.claims[keys[k]].reward === reward) {
          out.push(reward);
          break;
        }
      }
    }
    return out;
  }

  /** RC690: the currently displayed title is one of the two owned title receipts, or none. */
  static equippedTitleReward(): string {
    return typeof PeriodicTasks.state.equippedTitle === 'string' ? PeriodicTasks.state.equippedTitle : '';
  }

  /** Equip ONLY a title already owned in permanent receipts. Does not consume another reward or grant ownership. */
  static equipTitle(reward: string): boolean {
    if (reward !== 'title:curious' && reward !== 'title:persistent') {
      return false;
    }
    let owned: boolean = false;
    const keys: string[] = Object.keys(PeriodicTasks.state.claims);
    for (let i = 0; i < keys.length; i++) {
      if (PeriodicTasks.state.claims[keys[i]].reward === reward) {
        owned = true;
      }
    }
    if (!owned) {
      return false;
    }
    PeriodicTasks.state.equippedTitle = reward;
    PeriodicTasks.persist();
    return true;
  }

  /** Permanent receipt/ownership for XP and collectible grants. Callers must use the typed wallet API. */
  static claim(taskId: string, nowMs: number): PeriodicClaimResult {
    const task: PeriodicTaskDef | null = PeriodicTasks.findTask(taskId);
    if (task === null) {
      return { ok: false, reason: 'unknown-task', receipt: null, info: null };
    }
    const info: PeriodicTaskStatus = PeriodicTasks.inspect(task, nowMs);
    if (info.claimed) {
      return { ok: false, reason: 'already-claimed', receipt: null, info: info };
    }
    if (!info.completed) {
      return { ok: false, reason: 'not-completed', receipt: null, info: info };
    }
    if (!PeriodicTasks.isSupportedReward(task.reward)) {
      return { ok: false, reason: 'reward-not-implemented', receipt: null, info: info };
    }
    const receipt: PeriodicReceipt = {
      key: info.claimKey, taskId: task.id, periodId: info.periodId, kind: task.kind,
      reward: task.reward, claimedAtMs: nowMs
    };
    PeriodicTasks.state.claims[info.claimKey] = receipt;
    PeriodicTasks.persist();
    return { ok: true, reason: 'claimed', receipt: receipt, info: info };
  }

  static weekStart(): number {
    return PeriodicTasks.state.weekStart;
  }

  static pendingWeekStart(): number {
    const pend: PeriodicPending | null = PeriodicTasks.state.pending;
    return pend === null ? -1 : pend.weekStart;
  }

  /** User setting. Pending only; effective boundary never shortens the current week. */
  static requestWeekStart(desired: number, nowMs: number): PeriodicWeekRequest {
    if (!Number.isInteger(desired) || desired < 0 || desired > 6) {
      return { ok: false, reason: 'invalid-week-start', cancelled: false, effectiveDay: '' };
    }
    const s: PeriodicState = PeriodicTasks.state;
    PeriodicTasks.reconcile(nowMs);
    const cur: PeriodicPeriod = s.periods[s.active.weekly];
    if (desired === s.weekStart) {
      if (s.pending !== null) {
        cur.endDay = s.pending.baseEndDay;
        s.pending = null;
        PeriodicTasks.reconcile(nowMs);
        PeriodicTasks.persist();
        return { ok: true, reason: 'cancelled', cancelled: true, effectiveDay: '' };
      }
      return { ok: false, reason: 'unchanged', cancelled: false, effectiveDay: '' };
    }
    const baseEnd: number = s.pending !== null ? s.pending.baseEndDay : cur.endDay;
    const eff: number = PeriodicTasks.nextBoundary(baseEnd + 7, desired);
    s.pending = { weekStart: desired, baseEndDay: baseEnd, effectiveDay: eff };
    cur.endDay = eff;
    PeriodicTasks.persist();
    return { ok: true, reason: 'pending', cancelled: false, effectiveDay: PeriodicTasks.dayString(eff) };
  }

  /** Pure in-memory runtime contract; never touches preferences or app progress. */
  static selfTest(): string {
    const keepState: PeriodicState = PeriodicTasks.state;
    const keepPref: preferences.Preferences | null = PeriodicTasks.pref;
    const keepLoaded: boolean = PeriodicTasks.loaded;
    PeriodicTasks.pref = null;      // pure in-memory fixture: persist() is a no-op
    PeriodicTasks.loaded = true;    // recordSettlement only accepts events when attached/ready
    let passed: number = 0;
    const total: number = 9; // seven starts, settlement/claim idempotence, lengthen-only, rollback guard, reload, cosmetic ownership guard, read-only owned collection, multi-receipt projection
    try {
      const t: number = new Date(2024, 0, 10, 12, 0, 0).getTime(); // Wednesday local
      let weeksOk: boolean = true;
      for (let ws: number = 0; ws < 7; ws++) {
        const s: PeriodicState = PeriodicTasks.fresh();
        s.weekStart = ws;
        PeriodicTasks.state = s;
        PeriodicTasks.reconcile(t);
        const p: PeriodicPeriod = s.periods[s.active['weekly']];
        if (PeriodicTasks.dayOfWeek(p.startDay) !== ws || p.endDay - p.startDay !== 7) {
          weeksOk = false;
        }
      }
      if (weeksOk) { passed += 1; }
      const s: PeriodicState = PeriodicTasks.fresh();
      PeriodicTasks.state = s;
      const first: boolean = PeriodicTasks.recordSettlement('selftest:1', 'selftest', true, 60000, t);
      const dup: boolean = PeriodicTasks.recordSettlement('selftest:1', 'selftest', true, 60000, t);
      if (first && !dup && s.periods[s.active['weekly']].counts.plays === 1) { passed += 1; }
      const c1: PeriodicClaimResult = PeriodicTasks.claim('daily_solved_1', t);
      const c2: PeriodicClaimResult = PeriodicTasks.claim('daily_solved_1', t);
      if (c1.ok && !c2.ok && c2.reason === 'already-claimed') { passed += 1; }
      const oldId: string = s.active['weekly'];
      const baseEnd: number = s.periods[oldId].endDay;
      const req: PeriodicWeekRequest = PeriodicTasks.requestWeekStart(0, t);
      if (req.ok && s.active['weekly'] === oldId && s.periods[oldId].endDay >= baseEnd + 7) { passed += 1; }
      const stale: boolean = PeriodicTasks.recordSettlement('selftest:stale', 'old', true, 0, t - PERIODIC_DAY_MS);
      if (!stale && s.periods[oldId].counts.plays === 1) { passed += 1; }
      const saved: string = PeriodicTasks.serialize();
      const round: PeriodicState = PeriodicTasks.deserialize(saved);
      const claimStill: boolean = round.claims[c1.receipt !== null ? c1.receipt.key : ''] !== undefined;
      if (claimStill && round.weekStart === 1) { passed += 1; }
      const monthly: PeriodicPeriod = s.periods[s.active['monthly']];
      monthly.counts.games = ['selftest-a', 'selftest-b', 'selftest-c', 'selftest-d', 'selftest-e', 'selftest-f'];
      const collectible: PeriodicClaimResult = PeriodicTasks.claim('monthly_distinct_6', t);
      const collectibleAgain: PeriodicClaimResult = PeriodicTasks.claim('monthly_distinct_6', t);
      const equipped: boolean = PeriodicTasks.equipTitle('title:curious');
      const notOwned: boolean = PeriodicTasks.equipTitle('title:persistent');
      const notTitle: boolean = PeriodicTasks.equipTitle('decor:sprout_pot');
      const equippedReloaded: string = PeriodicTasks.deserialize(PeriodicTasks.serialize()).equippedTitle;
      if (collectible.ok && collectible.receipt !== null && collectible.receipt.reward === 'title:curious' &&
          collectibleAgain.reason === 'already-claimed' && s.claims[monthly.id + '|monthly_distinct_6'] !== undefined &&
          equipped && !notOwned && !notTitle && equippedReloaded === 'title:curious' &&
          PeriodicTasks.isSupportedReward('decor:sprout_pot') && !PeriodicTasks.isSupportedReward('title:not_in_catalog')) {
        passed += 1;
      }
      // RC705：XP 回执不算收藏；仅已领取的 title:curious 进入只读收藏列表，目录顺序稳定。
      const owned: string[] = PeriodicTasks.ownedCollectibles();
      if (owned.length === 1 && owned[0] === 'title:curious') { passed += 1; }
      // RC711：多件/重复/噪音回执的纯内存夹具（不持久化）。只读投影必须按固定目录顺序
      // 返回 badge→decor→title，同奖励跨周期重复回执只列一次，XP/未知奖励即使混入回执也不显示，
      // 且投影本身不增删、不改写任何回执或装备状态。
      const claimsBeforeFixtures: string = PeriodicTasks.serialize();
      s.claims['fixture:decor'] = { key: 'fixture:decor', taskId: 'selftest', periodId: 'fixture', kind: 'weekly', reward: 'decor:sprout_pot', claimedAtMs: t };
      s.claims['fixture:badge'] = { key: 'fixture:badge', taskId: 'selftest', periodId: 'fixture', kind: 'weekly', reward: 'badge:year_star', claimedAtMs: t };
      s.claims['fixture:title-repeat'] = { key: 'fixture:title-repeat', taskId: 'selftest', periodId: 'fixture', kind: 'weekly', reward: 'title:curious', claimedAtMs: t };
      s.claims['fixture:xp-noise'] = { key: 'fixture:xp-noise', taskId: 'selftest', periodId: 'fixture', kind: 'weekly', reward: 'xp:999', claimedAtMs: t };
      s.claims['fixture:unknown-noise'] = { key: 'fixture:unknown-noise', taskId: 'selftest', periodId: 'fixture', kind: 'weekly', reward: 'title:not_in_catalog', claimedAtMs: t };
      const claimsSeeded: string = PeriodicTasks.serialize();
      const multiOwned: string[] = PeriodicTasks.ownedCollectibles();
      const expectedOwned: string[] = ['badge:year_star', 'decor:sprout_pot', 'title:curious'];
      let orderOk: boolean = multiOwned.length === expectedOwned.length;
      if (orderOk) {
        for (let i = 0; i < expectedOwned.length; i++) {
          if (multiOwned[i] !== expectedOwned[i]) { orderOk = false; }
        }
      }
      if (claimsBeforeFixtures !== claimsSeeded && orderOk && multiOwned.indexOf('xp:999') < 0 &&
          multiOwned.indexOf('title:not_in_catalog') < 0 && PeriodicTasks.serialize() === claimsSeeded &&
          PeriodicTasks.equippedTitleReward() === 'title:curious') {
        passed += 1;
      }
    } catch (e) {
      PeriodicTasks.state = keepState;
      PeriodicTasks.pref = keepPref;
      PeriodicTasks.loaded = keepLoaded;
      return 'FAIL exception';
    }
    PeriodicTasks.state = keepState;
    PeriodicTasks.pref = keepPref;
    PeriodicTasks.loaded = keepLoaded;
    return (passed === total ? 'PASS ' : 'FAIL ') + passed + '/' + total;
  }
}

/**
 * RC701：周期收藏奖励的展示美术，严格按真实reward ID映射到已审核豆包原创图。
 * 仅用于周期任务行的小徽图与已佩戴称号身份条；不判断/不发放奖励、不改账本或equip规则。
 * 源图为 assets/doubao-art-expansion/reward_*.png；这里使用 tools/gen_reward_collectible_thumbs.py
 * 确定性派生的192×192 RGBA缩略图（7张合计583,790B），避免任务列表重复解码全尺寸图。
 */
export class PeriodicRewardArt {
  static has(reward: string): boolean {
    return reward === 'badge:steady_week' || reward === 'badge:monthly_focus'
      || reward === 'badge:year_star' || reward === 'decor:sprout_pot'
      || reward === 'decor:year_lantern' || reward === 'title:curious'
      || reward === 'title:persistent';
  }

  static of(reward: string): Resource {
    if (reward === 'badge:monthly_focus') { return $r('app.media.reward_art_badge_monthly_focus'); }
    if (reward === 'badge:year_star') { return $r('app.media.reward_art_badge_year_star'); }
    if (reward === 'decor:sprout_pot') { return $r('app.media.reward_art_decor_sprout_pot'); }
    if (reward === 'decor:year_lantern') { return $r('app.media.reward_art_decor_year_lantern'); }
    if (reward === 'title:curious') { return $r('app.media.reward_art_title_curious'); }
    if (reward === 'title:persistent') { return $r('app.media.reward_art_title_persistent'); }
    return $r('app.media.reward_art_badge_steady_week');
  }
}
