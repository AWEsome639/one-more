/**
 * One More Run —— 一局到底的 Roguelike 小游戏马拉松（2026-12-04，大胆做游戏）
 *
 * 规则（v1）：
 *  · 一局由连续关卡组成，三种挑战轮换：反应点靶 / 记忆序列 / 快算；
 *  · 每关限时；成功 → 选一个强化（护盾 / 慢一点 / 跳关）→ 下一关；
 *  · 失败时若有护盾则消耗护盾重试本关，否则跑局结束；
 *  · 分数 = 关卡进度 + 剩余时间；跑满 10 关算通关。
 *  · 不联网、无内购；随机种子按时间。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { ProgressStore } from '../core/ProgressStore';
import { AppClock } from '../core/AppClock';
import { LanRace } from '../core/LanRace';
import { Digits, L } from '../core/I18n';
import { CandleChart } from '../components/CandleChart';

const KIND_REFLEX: number = 0;
const KIND_MEMORY: number = 1;
const KIND_MATH: number = 2;
const KIND_RHYTHM: number = 3;
const WIN_STAGE: number = 10;

@Component
export struct GOneMoreRun {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private phase: string = 'idle';   // idle / play / upgrade / over
  @State private kind: number = 0;
  @State private stage: number = 1;
  @State private score: number = 0;
  @State private shields: number = 0;
  @State private slowMs: number = 0;
  @State private skips: number = 0;
  @State private msg: string = '';
  @State private timeLeft: number = 0;
  @State private timeTotal: number = 1;

  // 反应
  @State private targetX: number = 50;
  @State private targetY: number = 50;
  @State private targetOn: boolean = false;

  // 记忆
  @State private seq: string = '';
  @State private seqShow: boolean = false;
  @State private memChoices: string[] = [];
  @State private memAnswer: string = '';

  // 算术
  @State private mathText: string = '';
  @State private mathChoices: string[] = [];
  @State private mathAnswer: number = 0;

  // 节奏
  @State private beatPhase: string = 'wait';

  // 今日挑战
  @State private daily: boolean = false;
  @State private dailyBest: number = 0;
  @State private mod: number = 0;
  /** RC813：近 7 日挑战记录（day:score 逗号串）—— @StorageProp 让跑完每日挑战后蜡烛立刻重绘 */
  @StorageProp('omrDailyHistory') private dailyHist: string = '';
  /** RC824：近 7 日蜡烛可点选（-1 = 未手选，默认高亮最近有成绩的一天） */
  @State private histPick: number = -1;

  private timer: number = -1;
  private tickMs: number = 100;
  private startedAt: number = 0;
  private upgradeA: string = '';
  private upgradeB: string = '';
  private ready: boolean = false;
  private seedState: number = 0;
  private stageAt: number = 0;
  private dailyKey: string = '';

  aboutToAppear(): void {
    LanRace.noteStart();
    this.histPick = -1;
    this.dailyKey = this.dayKey();
    this.dailyBest = ProgressStore.omrDailyBest(this.dailyKey);
    this.runSelfTest();
    this.runFlowTest();
  }

  aboutToDisappear(): void {
    // ★ 宿主销毁组件时 tick 链还活着：不取消会在几秒后 fail→finish，把一局没结束的跑局结算掉
    this.cancelTimer();
    this.phase = 'idle';
  }

  /** 流程自测：记忆答对 → 强化 → 下一关，不依赖真实计时 */
  private runFlowTest(): void {
    this.startRun(false);
    this.cancelTimer();
    this.seqShow = false;
    const ans: string = this.memAnswer;
    this.pickSeq(ans);
    let ok: boolean = this.phase === 'upgrade' && this.stage === 2;
    const shBefore: number = this.shields;   // 富饶开局自带 1 盾，不能用固定值断言
    this.pickUpgrade('shield');
    this.cancelTimer();
    ok = ok && this.shields === shBefore + 1 && this.phase === 'play' && this.stage === 2;
    this.phase = 'idle';
    this.stage = 1;
    this.score = 0;
    this.shields = 0;
    this.slowMs = 0;
    this.skips = 0;
    this.msg = '';
    console.log('OMRTEST flow=' + (ok ? 'PASS' : 'FAIL'));
  }

  onRestart(): void {
    this.cancelTimer();
    this.phase = 'idle';
    this.stage = 1;
    this.score = 0;
    this.shields = 0;
    this.slowMs = 0;
    this.skips = 0;
    this.msg = '';
  }

  private cancelTimer(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
  }

  private dayKey(): string {
    const d = new Date();
    const m: number = d.getMonth() + 1;
    const dd: number = d.getDate();
    return String(d.getFullYear()) + (m < 10 ? '0' : '') + String(m) + (dd < 10 ? '0' : '') + String(dd);
  }

  private seedFor(daily: boolean): number {
    if (daily) {
      const k: string = this.dayKey();
      let h: number = 2166136261;
      for (let i = 0; i < k.length; i++) { h = (h ^ k.charCodeAt(i)) * 16777619; }
      return Math.abs(h) & 0x7fffffff;
    }
    return (Date.now() & 0x7fffffff);
  }

  private rnd(): number {
    this.seedState = (this.seedState * 1103515245 + 12345) & 0x7fffffff;
    return this.seedState / 0x7fffffff;
  }

  private startRun(daily: boolean): void {
    this.cancelTimer();
    this.daily = daily;
    this.dailyKey = this.dayKey();
    this.seedState = this.seedFor(daily);
    this.mod = Math.floor(this.rnd() * 4);
    this.dailyBest = ProgressStore.omrDailyBest(this.dailyKey);
    this.phase = 'play';
    this.stage = 1;
    this.score = 0;
    this.shields = this.mod === 3 ? 1 : 0;
    this.slowMs = 0;
    this.skips = 0;
    this.startedAt = Date.now();
    this.beginStage();
  }

  private beginStage(): void {
    this.kind = this.stage % 4;
    this.msg = '';
    this.targetOn = false;
    this.inputReset();
    if (this.kind === KIND_REFLEX) { this.beginReflex(); }
    else if (this.kind === KIND_MEMORY) { this.beginMemory(); }
    else if (this.kind === KIND_RHYTHM) { this.beginRhythm(); }
    else { this.beginMath(); }
  }

  private inputReset(): void {
    this.seq = '';
    this.seqShow = false;
    this.memChoices = [];
    this.mathChoices = [];
    this.mathText = '';
  }

  private baseTime(): number {
    const base: number = Math.max(1200, 1400 - Math.min(760, this.stage * 40)) + this.slowMs;
    return this.mod === 1 ? Math.round(base * 0.78) : base;
  }

  private startClock(ms: number): void {
    this.cancelTimer();
    this.timeTotal = ms;
    this.timeLeft = ms;
    this.stageAt = AppClock.netNow();
    this.timer = setTimeout(() => {
      this.timer = -1;
      this.tick();
    }, this.tickMs);
  }

  private tick(): void {
    if (this.phase !== 'play') { return; }
    if (AppClock.isPaused()) {
      this.timer = setTimeout(() => { this.timer = -1; this.tick(); }, this.tickMs);
      return;
    }
    this.timeLeft = this.timeTotal - (AppClock.netNow() - this.stageAt);
    if (this.timeLeft <= 0) {
      this.timeLeft = 0;
      this.fail('太慢了');
      return;
    }
    this.timer = setTimeout(() => {
      this.timer = -1;
      this.tick();
    }, this.tickMs);
  }

  private fail(why: string): void {
    this.cancelTimer();
    if (this.shields > 0) {
      this.shields = this.shields - 1;
      this.timeLeft = this.timeTotal;
      this.beginStage();
      this.msg = why + ' · ' + TG('护盾抵消');
      return;
    }
    this.phase = 'over';
    this.msg = why;
    this.finish(false);
  }

  private succeed(): void {
    this.cancelTimer();
    this.targetOn = false;
    const bonus: number = Math.max(0, Math.round(this.timeLeft / 100));
    let gain: number = Math.round((100 + this.stage * 10 + bonus) * this.gainMul());
    this.score = this.score + gain;
    if (this.stage >= WIN_STAGE) {
      this.phase = 'over';
      this.msg = TG('跑满十关');
      this.finish(true);
      return;
    }
    this.stage = this.stage + 1;
    this.phase = 'upgrade';
    this.rollUpgrades();
  }

  private finish(win: boolean): void {
    if (this.daily) {
      ProgressStore.saveOmrDaily(this.dailyKey, this.score);
      this.dailyBest = ProgressStore.omrDailyBest(this.dayKey());
    }
    const r: GameResult = {
      gameId: 'one_more_run', solved: win,
      score: this.score, durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  // ── 反应 ──
  private beginReflex(): void {
    this.targetX = 12 + Math.floor(this.rnd() * 76);
    this.targetY = 18 + Math.floor(this.rnd() * 64);
    this.targetOn = true;
    this.cancelTimer();
    this.startClock(this.baseTime() + 1800);
  }

  private hitTarget(): void {
    if (!this.targetOn) { return; }
    Haptics.tap();
    this.targetOn = false;
    this.succeed();
  }

  // ── 记忆 ──
  private beginMemory(): void {
    const len: number = Math.min(8, 3 + Math.floor(this.stage / 2));
    let s: string = '';
    for (let i = 0; i < len; i++) { s += String(Math.floor(this.rnd() * 10)); }
    this.memAnswer = s;
    this.seq = s;
    this.seqShow = true;
    this.memChoices = [s];
    while (this.memChoices.length < 3) {
      let c: string = '';
      const n: number = len;
      for (let i = 0; i < n; i++) { c += String(Math.floor(this.rnd() * 10)); }
      if (this.memChoices.indexOf(c) < 0) { this.memChoices.push(c); }
    }
    this.memChoices.sort(() => this.rnd() - 0.5);
    this.cancelTimer();
    this.timer = setTimeout(() => {
      this.timer = -1;
      if (this.phase === 'play' && this.kind === KIND_MEMORY) {
        this.seqShow = false;
        this.startClock(this.baseTime() + 3000);
      }
    }, 1400 + this.baseTime());
  }

  private pickSeq(s: string): void {
    if (this.seqShow) { return; }
    if (s === this.memAnswer) { this.succeed(); } else { this.fail(TG('记错了')); }
  }

  // ── 算术 ──
  private beginMath(): void {
    const max: number = Math.min(20, 6 + Math.floor(this.stage / 2));
    const a: number = 2 + Math.floor(this.rnd() * max);
    const b: number = 2 + Math.floor(this.rnd() * max);
    const mul: boolean = this.rnd() < 0.5;
    const ans: number = mul ? a * b : a + b;
    this.mathAnswer = ans;
    this.mathText = a + (mul ? ' × ' : ' + ') + b + ' = ?';
    const opts: number[] = [ans];
    let guard: number = 0;
    while (opts.length < 4 && guard < 60) {
      guard++;
      const d: number = ans + (Math.floor(this.rnd() * 11) - 5);
      if (d >= 0 && opts.indexOf(d) < 0) { opts.push(d); }
    }
    opts.sort(() => this.rnd() - 0.5);
    this.mathChoices = opts.map((n: number) => String(n));
    this.startClock(this.baseTime() + 2800);
  }

  private pickMath(s: string): void {
    if (Number(s) === this.mathAnswer) { this.succeed(); } else { this.fail(TG('算错了')); }
  }

  // ── 节奏 ──
  private beginRhythm(): void {
    this.beatPhase = 'wait';
    this.cancelTimer();
    this.timer = setTimeout(() => {
      this.timer = -1;
      if (this.phase === 'play' && this.kind === KIND_RHYTHM) {
        this.beatPhase = 'go';
        this.startClock(this.baseTime() + 500);
      }
    }, 600 + Math.floor(this.rnd() * 500));
  }

  private tapBeat(): void {
    if (this.phase !== 'play' || this.kind !== KIND_RHYTHM) { return; }
    if (this.beatPhase === 'wait') { this.fail(TG('太早了')); return; }
    if (this.beatPhase === 'go') { this.succeed(); }
  }

  // ── 强化 ──
  private rollUpgrades(): void {
    const pool: string[] = this.mod === 2 ? ['slow', 'skip'] : ['shield', 'slow', 'skip'];
    pool.sort(() => this.rnd() - 0.5);
    this.upgradeA = pool[0];
    this.upgradeB = pool[1];
  }

  private upName(id: string): string {
    if (id === 'shield') { return TG('护盾'); }
    if (id === 'slow') { return TG('慢一点'); }
    return TG('跳关');
  }

  private pickUpgrade(id: string): void {
    Haptics.tap();
    if (id === 'shield') { this.shields = this.shields + 1; }
    else if (id === 'slow') { this.slowMs = Math.min(900, this.slowMs + 250); }
    else { this.skips = this.skips + 1; }
    // ★ 只有「选跳关」才消费押存的跳关；选护盾/慢一点不能顺手烧掉
    if (id === 'skip' && this.skips > 0 && this.stage % 4 === 0) {
      this.skips = this.skips - 1;
      this.stage = this.stage + 1;
      this.score = this.score + 50;
    }
    this.phase = 'play';
    this.beginStage();
  }

  // ── 自测 ──
  private runSelfTest(): void {
    let ok: boolean = true;
    // 反应窗口
    const oldStage: number = this.stage;
    this.stage = 5;
    if (this.baseTime() < 1200) { ok = false; }
    // 记忆长度
    this.kind = KIND_MEMORY;
    this.beginMemory();
    if (this.memAnswer.length < 3 || this.memChoices.indexOf(this.memAnswer) < 0) { ok = false; }
    // 算术答案在选项里
    this.kind = KIND_MATH;
    this.beginMath();
    if (this.mathChoices.indexOf(String(this.mathAnswer)) < 0) { ok = false; }
    // 反应：靶子应立即出现且有时限
    this.kind = KIND_REFLEX;
    this.beginReflex();
    if (!this.targetOn || this.timeLeft <= 0) { ok = false; }
    this.cancelTimer();
    // 变体：名称非空；铁人强化池不含护盾
    const oldMod: number = this.mod;
    this.mod = 2;
    this.rollUpgrades();
    if (this.upgradeA === 'shield' || this.upgradeB === 'shield') { ok = false; }
    this.mod = 0;
    if (this.modName().length === 0) { ok = false; }
    const g0: number = Math.round(100 * this.gainMul());
    this.mod = 1;
    if (Math.round(100 * this.gainMul()) <= g0) { ok = false; }
    this.mod = 3;
    if (Math.round(100 * this.gainMul()) >= g0) { ok = false; }
    this.mod = oldMod;
    // 每日挑战：同一天种子应产生同一随机序列；今日最佳可读写
    this.seedState = this.seedFor(true);
    const r1: number = this.rnd();
    this.seedState = this.seedFor(true);
    const r2: number = this.rnd();
    if (r1 !== r2) { ok = false; }
    const dSave: string = AppStorage.get<string>('omrDailyDay') ?? '';
    const sSave: string = AppStorage.get<string>('omrDailyScore') ?? '0';
    const hSave: string = ProgressStore.omrDailyHistory();
    ProgressStore.saveOmrDaily('19990101', 7);
    if (ProgressStore.omrDailyBest('19990101') !== 7) { ok = false; }
    if (ProgressStore.omrDailyHistory().indexOf('19990101:7') < 0) { ok = false; }
    // RC813：近 7 日蜡烛解析 —— 自测日期过滤、负分钳 0、日号刻度与分数一一对齐
    ProgressStore.restoreOmrHistory('20261230:120,20261231:240,20270101:-5,19990101:7');
    const cs: number[] = this.histScores();
    const cl: string[] = this.histLabels();
    if (cs.length !== 3 || cs[0] !== 120 || cs[1] !== 240 || cs[2] !== 0) { ok = false; }
    if (cl.length !== 3 || cl[0] !== '30' || cl[1] !== '31' || cl[2] !== '1') { ok = false; }
    ProgressStore.restoreOmrDaily(dSave, parseInt(sSave, 10) || 0);
    ProgressStore.restoreOmrHistory(hSave);
    // 节奏：进关处于等待拍点，点太早判负
    this.kind = KIND_RHYTHM;
    this.beginRhythm();
    if (this.beatPhase !== 'wait') { ok = false; }
    this.cancelTimer();
    // ★ 真测试：第 4 关押着 1 个跳关时选护盾，跳关必须还在（旧代码会失败）
    const sk0: number = this.skips;
    const sh0: number = this.shields;
    this.stage = 4; this.skips = 1; this.shields = 0; this.phase = 'upgrade';
    this.pickUpgrade('shield');
    if (this.skips !== 1) { ok = false; }
    this.cancelTimer(); this.phase = 'idle'; this.stage = 1;
    this.skips = sk0; this.shields = sh0;
    this.cancelTimer();
    this.phase = 'idle';
    this.stage = 1;
    this.score = 0;
    this.slowMs = 0;
    this.skips = 0;
    this.msg = '';
    this.stage = oldStage;
    console.log('OMRTEST self=' + (ok ? 'PASS' : 'FAIL'));
  }

  private gainMul(): number {
    if (this.mod === 1) { return 1.4; }
    if (this.mod === 2) { return 1.3; }
    if (this.mod === 3) { return 0.85; }
    return 1;
  }

  private modName(): string {
    if (this.mod === 1) { return TG('疾风'); }
    if (this.mod === 2) { return TG('铁人'); }
    if (this.mod === 3) { return TG('富饶'); }
    return TG('标准跑');
  }

  /** RC813：近 7 日挑战记录 → 蜡烛走势数据（奥森 2027-01-01：图表统一蜡烛形态，界面不写那两个字）。
   *  来源 ProgressStore 'omrDailyHistory' = "20261230:120,20261231:240"（旧→新，最新一天在最后）。
   *  每天一根：open = 前一天分数（首日 0）、close = 当天分数；过滤自测写的 1999 日期；
   *  分数钳到 ≥0（组件几何按非负值算）；空 = 不画。 */
  private histScores(): number[] {
    const out: number[] = [];
    const raw: string = this.dailyHist;
    if (raw.length === 0) { return out; }
    const parts: string[] = raw.split(',');
    for (let i = 0; i < parts.length; i++) {
      const idx: number = parts[i].indexOf(':');
      if (idx > 0) {
        const day: string = parts[i].substring(0, idx);
        // 自测用 19990101 写历史，展示时过滤掉测试日期
        if (parseInt(day.substring(0, 4), 10) >= 2000) {
          let v: number = parseInt(parts[i].substring(idx + 1), 10) || 0;
          if (v < 0) { v = 0; }
          out.push(v);
        }
      }
    }
    return out;
  }

  /** 蜡烛刻度 = 每天记录的日号（与 histScores 一一对齐，本语数字） */
  private histLabels(): string[] {
    const out: string[] = [];
    const raw: string = this.dailyHist;
    if (raw.length === 0) { return out; }
    const parts: string[] = raw.split(',');
    for (let i = 0; i < parts.length; i++) {
      const idx: number = parts[i].indexOf(':');
      if (idx > 0) {
        const day: string = parts[i].substring(0, idx);
        if (parseInt(day.substring(0, 4), 10) >= 2000 && day.length >= 8) {
          out.push(Digits(String(parseInt(day.substring(6, 8), 10)), this.langCode));
        }
      }
    }
    return out;
  }

  /** RC824：与 histScores 对齐的日期串（YYYYMMDD，过滤测试日期） */
  private histDays(): string[] {
    const out: string[] = [];
    const raw: string = this.dailyHist;
    if (raw.length === 0) { return out; }
    const parts: string[] = raw.split(',');
    for (let i = 0; i < parts.length; i++) {
      const idx: number = parts[i].indexOf(':');
      if (idx > 0) {
        const day: string = parts[i].substring(0, idx);
        if (parseInt(day.substring(0, 4), 10) >= 2000 && day.length >= 8) {
          out.push(day);
        }
      }
    }
    return out;
  }

  /** RC824：当前高亮 / 详情的格 —— 手动点选优先；否则默认最后一个有分数 (>0) 的格；全 0 则最后一格 */
  private pickedHistIdx(count: number): number {
    if (count <= 0) { return -1; }
    if (this.histPick >= 0 && this.histPick < count) { return this.histPick; }
    const vals: number[] = this.histScores();
    for (let i = vals.length - 1; i >= 0; i--) {
      if (vals[i] > 0) { return i; }
    }
    return vals.length - 1;
  }

  private onHistPick(i: number): void {
    const cnt: number = this.histScores().length;
    if (i < 0 || i >= cnt) { return; }
    this.histPick = i;
    try {
      Haptics.tick();
    } catch (e) {
    }
  }

  /** RC824：选中那天的详情 —— 「12月31日 · 得分 880」（复用既有 {m}{d}日 / 1月…12月 / 得分 键与本语数字，零新增 i18n） */
  private histDetailText(): string {
    const observed: string = this.langCode;
    if (observed.length < 0) { return ''; }
    const vals: number[] = this.histScores();
    const days: string[] = this.histDays();
    const idx: number = this.pickedHistIdx(vals.length);
    if (idx < 0 || idx >= vals.length || idx >= days.length) { return ''; }
    const day: string = days[idx];
    if (day.length < 8) { return ''; }
    let m: number = parseInt(day.substring(4, 6), 10);
    let d: number = parseInt(day.substring(6, 8), 10);
    if (m < 1) { m = 1; }
    if (m > 12) { m = 12; }
    if (d < 1) { d = 1; }
    const men: string[] = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    let ds: string = L('{m}{d}日', '{m} {d}');
    ds = ds.replace('{m}', L(m + '月', men[m - 1]));
    ds = ds.replace('{d}', Digits(String(d), this.langCode));
    return ds + ' · ' + L('得分', 'Score') + ' ' + Digits(String(vals[idx]), this.langCode);
  }

  /** 极小屏（高 <340vp）兜底的一行数字摘要（不占蜡烛高度；手机/折叠/平板都画蜡烛） */
  private histText(): string {
    const vals: number[] = this.histScores();
    const ss: string[] = [];
    for (let i = 0; i < vals.length; i++) { ss.push(Digits(String(vals[i]), this.langCode)); }
    return TG('近7日') + ' ' + ss.join(' · ');
  }

  private bestLine(): string {
    const b: number = ProgressStore.bestOf('one_more_run');
    return b > 0 ? (TG('最佳') + ' ' + String(b) + TG('分')) : TG('还没有纪录');
  }

  build() {
    Column({ space: Space.md }) {
      if (this.phase === 'idle') {
        Column({ space: Space.sm }) {
          Text(TG('一局到底')).fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
            .fontColor(Skin.inkColor(this.theme.ink))
          Text(TG('反应、记忆、快算轮换，输了就重来')).fontSize(FontSize.sm)
            .fontColor(Skin.inkSoftColor(this.theme.inkSoft)).textAlign(TextAlign.Center)
          // RC813：近 7 日每日挑战成绩 = 7 根蜡烛（open=前一天分数 close=当天分数，刻度=日号）；
          //   极小屏（手表 / 显示大小最小）放不下降级回一行数字摘要，不挤按钮。
          if (this.histScores().length > 0) {
            if (Bp.tinyScreen()) {
              Text(this.histText()).fontSize(FontSize.xxs)
                .fontColor(Skin.inkSoftColor(this.theme.inkSoft))
            } else {
              Column({ space: 4 }) {
                Text(TG('近7日')).fontSize(FontSize.xs)
                  .fontColor(Skin.inkSoftColor(this.theme.inkSoft))
                CandleChart({
                  values: this.histScores(),
                  labels: this.histLabels(),
                  chartH: 46,
                  spacing: 3,
                  showLabels: true,
                  pickable: true,
                  selIdx: this.pickedHistIdx(this.histScores().length),
                  onPick: (i: number) => { this.onHistPick(i); }
                })
                if (this.histDetailText().length > 0) {
                  Text(this.histDetailText())
                    .fontSize(FontSize.xxs)
                    .fontWeight(FontWeight.Medium)
                    .fontColor(Skin.inkSoftColor(this.theme.inkSoft))
                    .width('100%')
                    .textAlign(TextAlign.Center)
                    .maxLines(2)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
              }
              .width('100%')
              .constraintSize({ maxWidth: 260 })
            }
          }
          Text(this.bestLine()).fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
          if (this.dailyBest > 0) {
            Text(TG('今日最佳') + ' ' + String(this.dailyBest) + TG('分'))
              .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
          }
          Row({ space: Space.md }) {
            Text(TG('开始跑局')).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.primary))
              .padding({ left: Space.lg, right: Space.lg, top: Space.sm, bottom: Space.sm })
              .backgroundColor(Palette.primary).borderRadius(Radius.full)
              .onClick(() => { Haptics.tap(); this.startRun(false); })
            Text(TG('今日挑战')).fontSize(FontSize.md).fontColor(this.theme.ink)
              .padding({ left: Space.lg, right: Space.lg, top: Space.sm, bottom: Space.sm })
              .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.full)
              .onClick(() => { Haptics.tap(); this.startRun(true); })
          }
        }.width('100%').padding(Space.xl)
      } else if (this.phase === 'play') {
        Text(this.t('第') + String(this.stage) + this.t('关') + '  ·  ' + String(this.score) + this.t('分') +
          (this.shields > 0 ? '  ·  🛡' + String(this.shields) : ''))
          .fontSize(FontSize.sm).fontColor(Skin.inkColor(this.theme.ink))
        Text(TG('变体') + ' · ' + this.modName()).fontSize(FontSize.xxs)
          .fontColor(Skin.inkSoftColor(this.theme.inkSoft))
        Text('⏱ ' + String(Math.max(0, Math.ceil(this.timeLeft / 100)))).fontSize(FontSize.xs)
          .fontColor(Skin.inkSoftColor(this.theme.inkSoft))
        if (this.kind === KIND_REFLEX) {
          Stack() {
            if (this.targetOn) {
              Text('●')
                .fontSize(42).fontColor(Palette.primary)
                .position({ x: String(this.targetX) + '%', y: String(this.targetY) + '%' })
                .onClick(() => { this.hitTarget(); })
            } else {
              Text(TG('准备')).fontSize(FontSize.lg).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
            }
          }
          .width('100%').height(Bp.height * 0.42)
          .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.lg)
        } else if (this.kind === KIND_MEMORY) {
          if (this.seqShow) {
            Text(TG('记住这串数字')).fontSize(FontSize.sm).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
            Text(this.seq).fontSize(34).fontWeight(FontWeight.Bold).fontColor(Skin.inkColor(this.theme.ink))
          } else {
            Text(TG('哪一串？')).fontSize(FontSize.sm).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
            ForEach(this.memChoices, (s: string) => {
              Text(s).fontSize(FontSize.lg).fontColor(Skin.inkColor(this.theme.ink))
                .padding({ left: Space.lg, right: Space.lg, top: Space.xs, bottom: Space.xs })
                .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
                .onClick(() => { this.pickSeq(s); })
            }, (s: string) => s)
          }
        } else if (this.kind === KIND_RHYTHM) {
          Text(this.beatPhase === 'wait' ? TG('等待节拍') : TG('点！'))
            .fontSize(this.beatPhase === 'wait' ? FontSize.lg : 40)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.beatPhase === 'wait' ? Skin.inkSoftColor(this.theme.inkSoft) : Palette.primary)
          Text('●').fontSize(48).fontColor(this.beatPhase === 'wait' ? this.theme.surfaceAlt : Palette.primary)
            .onClick(() => { this.tapBeat(); })
        } else {
          Text(this.mathText).fontSize(30).fontWeight(FontWeight.Bold).fontColor(Skin.inkColor(this.theme.ink))
          Row({ space: Space.sm }) {
            ForEach(this.mathChoices, (s: string) => {
              Text(s).fontSize(FontSize.lg).fontColor(Skin.inkColor(this.theme.ink))
                .padding({ left: Space.lg, right: Space.lg, top: Space.xs, bottom: Space.xs })
                .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.md)
                .onClick(() => { this.pickMath(s); })
            }, (s: string) => s)
          }
        }
        Text(this.msg).fontSize(FontSize.sm).fontColor(Palette.warning)
      } else if (this.phase === 'upgrade') {
        Text(TG('选一个强化')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(Skin.inkColor(this.theme.ink))
        Text(TG('下一关会更难')).fontSize(FontSize.sm).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
        Row({ space: Space.md }) {
          Text(this.upName(this.upgradeA)).fontSize(FontSize.md).fontColor(Skin.inkColor(this.theme.ink))
            .padding({ left: Space.lg, right: Space.lg, top: Space.sm, bottom: Space.sm })
            .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.lg)
            .onClick(() => { this.pickUpgrade(this.upgradeA); })
          Text(this.upName(this.upgradeB)).fontSize(FontSize.md).fontColor(Skin.inkColor(this.theme.ink))
            .padding({ left: Space.lg, right: Space.lg, top: Space.sm, bottom: Space.sm })
            .backgroundColor(this.theme.surfaceAlt).borderRadius(Radius.lg)
            .onClick(() => { this.pickUpgrade(this.upgradeB); })
        }
      } else {
        Text(this.msg.length > 0 ? this.msg : TG('跑局结束')).fontSize(FontSize.lg)
          .fontWeight(FontWeight.Bold).fontColor(Skin.inkColor(this.theme.ink))
        Text(String(this.score) + this.t('分') + '  ·  ' + this.t('跑到第') + String(this.stage) + this.t('关'))
          .fontSize(FontSize.sm).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
        Text(TG('再来一局')).fontSize(FontSize.md).fontColor(Accent.inkOn(Palette.primary))
          .padding({ left: Space.xl, right: Space.xl, top: Space.sm, bottom: Space.sm })
          .backgroundColor(Palette.primary).borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.startRun(false); })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ left: Space.md, right: Space.md })
    .backgroundColor(Skin.pageBg(this.theme.bg))
  }

  private t(zh: string): string { return TG(zh); }
}
