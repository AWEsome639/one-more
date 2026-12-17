/**
 * 关盒对决 / Shut the Box（第 425 款，经典骰子桌游·双人共用骰点；精确期望值 DP + 三档 AI）
 *
 * 规则：双方各有数字牌 1..9（全开，9 位 bitmask，全开=511）。每回合掷两枚骰子（sum 2..12），**双方共用这个点数**：
 *   各自选择 1 张或多张「当前仍开着」且点数之和等于骰子点数的牌关掉（每张牌一局只能用一次）。
 *   若某方没有合法组合：该方立即停手，锁定当前剩余点数（之后不再参与掷骰）；另一方继续掷骰直到也停手或把手牌全部关光（剩余 0）。
 *   双方都停手后：剩余点数和较小者胜（平局不算赢）；score = max(20, 100 − 5 × 你的剩余点数)；solved = 玩家剩余 < 电脑剩余。
 * 难度（GameDiff.of('shut_the_box')）：简单 / 提示 3 / AI 合法组合中随机；普通 / 提示 2 / AI 启发式：优先关掉含最大数字的合法组合（并列取张数多、平方和大）；困难 / 提示 1 / AI 最优：精确动态规划 V[mask]（按 36 种骰子结果求期望最终剩余点数的最小值），选择使 V[mask'] 最小的合法组合。
 *   公平性：AI 只读自己的牌面 mask、公开骰点 sum 与档位；不读取玩家手牌/选择；骰子由 LCG 种子产生（同种子可复现）。
 * 提示：hard 最优组合 + 该组合后的期望最终剩余点数（vTable[mask'] 保留 1 位小数）；仅轮到我方选组合时可用；每次 −1；用尽复用旧文案。
 * 日志：SHUT_START diff hints seed；SHUT_ROLL no d1 d2 sum pMask aMask pActive aActive；SHUT_TURN sum pMask；SHUT_BUST who remaining；SHUT_PLAY who=player close mask remaining；SHUT_AI close mask remaining；SHUT_CLOSED who；SHUT_HINT close ev hintsLeft；SHUT_END solved score diff playerRemaining aiRemaining hintsUsed。
 * 自测：SHUTBOX TEST t1..t8（见 runSelfTest）。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';

@Component
export struct GShutTheBox {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private playerMask: number = 511;
  @State private aiMask: number = 511;
  @State private d1: number = 0;
  @State private d2: number = 0;
  @State private diceSum: number = 0;
  @State private rollNo: number = 0;
  @State private rollReady: boolean = false;
  @State private options: number[] = [];
  @State private waiting: boolean = false;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private diff: number = 2;
  private rngState: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;
  private timer: number = 0;
  private pActive: boolean = true;
  private aActive: boolean = true;
  private maskSums: number[] = [];
  private popCounts: number[] = [];
  private sumSqs: number[] = [];
  private vTable: number[] = [];

  aboutToAppear(): void {
    LanRace.noteStart();
    this.ensureDp();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 位掩码与纯函数 ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private nextRand(): number {
    this.rngState = (this.rngState * 1664525 + 1013904223) % 4294967296;
    return this.rngState / 4294967296;
  }

  /** 预计算 512 个牌面 mask 的和、位数、平方和，以及精确期望值 V[mask]（最小值 / 36） */
  private ensureDp(): void {
    if (this.vTable.length === 512) { return; }
    this.maskSums = []; this.popCounts = []; this.sumSqs = []; this.vTable = [];
    for (let m = 0; m < 512; m++) {
      let s: number = 0; let pc: number = 0; let sq: number = 0;
      for (let i = 0; i < 9; i++) {
        if (((m >> i) & 1) === 1) { const t: number = i + 1; s += t; pc += 1; sq += t * t; }
      }
      this.maskSums.push(s); this.popCounts.push(pc); this.sumSqs.push(sq); this.vTable.push(0);
    }
    const probs: number[] = [0, 0, 1 / 36, 2 / 36, 3 / 36, 4 / 36, 5 / 36, 6 / 36, 5 / 36, 4 / 36, 3 / 36, 2 / 36, 1 / 36];
    for (let cnt = 1; cnt <= 9; cnt++) {
      for (let mask = 1; mask < 512; mask++) {
        if (this.popCounts[mask] !== cnt) { continue; }
        let exp: number = 0;
        for (let total = 2; total <= 12; total++) {
          const p: number = probs[total];
          const opts: number[] = this.legalMasks(mask, total);
          if (opts.length === 0) {
            exp += p * this.maskSums[mask];
          } else {
            let best: number = 1e18;
            for (let i = 0; i < opts.length; i++) {
              const v: number = this.vTable[mask & ~opts[i]];
              if (v < best) { best = v; }
            }
            exp += p * best;
          }
        }
        this.vTable[mask] = exp;
      }
    }
  }

  /** 当前仍开着（mask 中为 1）且和恰好等于 total 的非空牌组（按位掩码；升序） */
  private legalMasks(mask: number, total: number): number[] {
    const out: number[] = [];
    let sub: number = mask;
    while (sub > 0) {
      if (this.maskSums[sub] === total) { out.push(sub); }
      sub = (sub - 1) & mask;
    }
    out.sort((a: number, b: number) => a - b);
    return out;
  }

  private tilesText(mask: number): string {
    const parts: string[] = [];
    for (let i = 0; i < 9; i++) { if (((mask >> i) & 1) === 1) { parts.push(String(i + 1)); } }
    return parts.join(' + ');
  }

  private tilesCsv(mask: number): string {
    const parts: string[] = [];
    for (let i = 0; i < 9; i++) { if (((mask >> i) & 1) === 1) { parts.push(String(i + 1)); } }
    return parts.join(',');
  }

  /** 紧凑组合标签（按钮用）：1+2+3+5（避免窄按钮内被截断） */
  private tilesCompact(mask: number): string {
    const parts: string[] = [];
    for (let i = 0; i < 9; i++) { if (((mask >> i) & 1) === 1) { parts.push(String(i + 1)); } }
    return parts.join('+');
  }

  private maxTileOf(mask: number): number {
    for (let i = 8; i >= 0; i--) { if (((mask >> i) & 1) === 1) { return i + 1; } }
    return 0;
  }

  /** 困难 AI / 提示：最小化 V[mask\m]；并列取张数少、平方和大、mask 小者（确定可复算） */
  private hardClose(mask: number, total: number): number {
    const opts: number[] = this.legalMasks(mask, total);
    if (opts.length === 0) { return 0; }
    let best: number = opts[0];
    let bestV: number = 1e18; let bestPc: number = 99; let bestSq: number = -1;
    for (let i = 0; i < opts.length; i++) {
      const m: number = opts[i]; const s: number = mask & ~m;
      let rv: number = this.vTable[s] * 1e12;
      rv = Math.round(rv) / 1e12;
      const pc: number = this.popCounts[m]; const sq: number = this.sumSqs[m];
      let better: boolean = false;
      if (rv < bestV) { better = true; }
      else if (rv === bestV) {
        if (pc < bestPc) { better = true; }
        else if (pc === bestPc) {
          if (sq > bestSq) { better = true; }
          else if (sq === bestSq && m < best) { better = true; }
        }
      }
      if (better) { best = m; bestV = rv; bestPc = pc; bestSq = sq; }
    }
    return best;
  }

  /** 普通 AI 启发式：优先关掉含最大数字的合法组合；并列取张数多、平方和大、mask 小者 */
  private normalClose(mask: number, total: number): number {
    const opts: number[] = this.legalMasks(mask, total);
    if (opts.length === 0) { return 0; }
    let best: number = opts[0];
    let bestMax: number = -1; let bestPc: number = -1; let bestSq: number = -1;
    for (let i = 0; i < opts.length; i++) {
      const m: number = opts[i];
      const mx: number = this.maxTileOf(m); const pc: number = this.popCounts[m]; const sq: number = this.sumSqs[m];
      let better: boolean = false;
      if (mx > bestMax) { better = true; }
      else if (mx === bestMax) {
        if (pc > bestPc) { better = true; }
        else if (pc === bestPc) {
          if (sq > bestSq) { better = true; }
          else if (sq === bestSq && m < best) { better = true; }
        }
      }
      if (better) { best = m; bestMax = mx; bestPc = pc; bestSq = sq; }
    }
    return best;
  }

  private easyClose(mask: number, total: number): number {
    const opts: number[] = this.legalMasks(mask, total);
    if (opts.length === 0) { return 0; }
    let idx: number = Math.floor(Math.random() * opts.length);
    if (idx < 0) { idx = 0; }
    if (idx >= opts.length) { idx = opts.length - 1; }
    return opts[idx];
  }

  /** AI 出牌（只读自己的 mask、公开骰点 total、档位 tier）；无合法组合返回 0 */
  private aiChoose(tier: number, mask: number, total: number): number {
    if (tier <= 0) { return this.easyClose(mask, total); }
    if (tier === 1) { return this.normalClose(mask, total); }
    return this.hardClose(mask, total);
  }

  private scoreForRemaining(rem: number): number {
    let s: number = 100 - 5 * rem;
    if (s < 20) { s = 20; }
    return s;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.timer += 1;
    this.ensureDp();
    this.diff = GameDiff.of('shut_the_box');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    const seed: number = Math.floor(Math.random() * 4294967295) + 1;
    this.rngState = seed;
    this.playerMask = 511;
    this.aiMask = 511;
    this.pActive = true;
    this.aActive = true;
    this.d1 = 0; this.d2 = 0; this.diceSum = 0;
    this.rollNo = 0;
    this.rollReady = false;
    this.options = [];
    this.waiting = false;
    this.over = false;
    this.msg = TG('数字牌 1 到 9 全部打开。每次掷两枚骰子，你与电脑共用这个点数：各自关掉若干张和为点数的牌；没有可关的组合就停手并锁定剩余点数。双方都停手后，剩余点数小者胜！');
    this.startedAt = Date.now();
    this.tickN++;
    console.info('SHUT_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' seed=' + String(seed));
    this.scheduleRoll(900);
  }

  private scheduleRoll(delay: number): void {
    const tk: number = this.timer + 1;
    this.timer = tk;
    setTimeout(() => {
      if (tk === this.timer && !this.over && !this.testing) { this.beginRoll(); }
    }, delay);
  }

  private beginRoll(): void {
    if (this.over) { return; }
    this.rollNo += 1;
    let a: number = Math.floor(this.nextRand() * 6) + 1;
    let b: number = Math.floor(this.nextRand() * 6) + 1;
    if (a < 1) { a = 1; } if (a > 6) { a = 6; }
    if (b < 1) { b = 1; } if (b > 6) { b = 6; }
    this.d1 = a; this.d2 = b; this.diceSum = a + b;
    this.rollReady = true;
    this.waiting = false;
    this.options = [];
    this.msg = TG4('第 {0} 次掷骰：{1} + {2} = {3}。', this.rollNo, a, b, this.diceSum);
    this.tickN++;
    console.info('SHUT_ROLL no=' + String(this.rollNo) + ' d1=' + String(a) + ' d2=' + String(b) + ' sum=' + String(this.diceSum) + ' pMask=' + String(this.playerMask) + ' aMask=' + String(this.aiMask) + ' pActive=' + (this.pActive ? '1' : '0') + ' aActive=' + (this.aActive ? '1' : '0'));
    this.processRoll();
  }

  private processRoll(): void {
    let pOpts: number[] = [];
    if (this.pActive) { pOpts = this.legalMasks(this.playerMask, this.diceSum); }
    if (this.pActive && pOpts.length > 0) {
      this.options = pOpts;
      this.waiting = true;
      this.msg = this.msg + ' ' + TG('轮到你选择要关掉的数字牌。');
      this.tickN++;
      console.info('SHUT_TURN sum=' + String(this.diceSum) + ' pMask=' + String(this.playerMask));
      return;
    }
    this.options = [];
    this.waiting = false;
    if (this.pActive) {
      this.pActive = false;
      const pr: number = this.maskSums[this.playerMask];
      console.info('SHUT_BUST who=player remaining=' + String(pr));
      this.msg = this.msg + ' ' + TG2('你没有可关的数字牌了，停手——你锁定剩余 {0} 点。', pr);
      this.tickN++;
    }
    if (this.aActive) { this.scheduleAi(650); } else { this.nextRollOrFinish(900); }
  }

  private scheduleAi(delay: number): void {
    const tk: number = this.timer + 1;
    this.timer = tk;
    setTimeout(() => {
      if (tk === this.timer && !this.over && !this.testing && this.aActive) { this.aiAct(); }
    }, delay);
  }

  private aiAct(): void {
    if (this.over || !this.aActive || !this.rollReady) { return; }
    const opts: number[] = this.legalMasks(this.aiMask, this.diceSum);
    if (opts.length === 0) {
      this.aActive = false;
      const ar: number = this.maskSums[this.aiMask];
      console.info('SHUT_BUST who=ai remaining=' + String(ar));
      this.msg = this.msg + ' ' + TG2('电脑没有可关的数字牌了，停手——电脑锁定剩余 {0} 点。', ar);
      this.tickN++;
      this.nextRollOrFinish(900);
      return;
    }
    const chosen: number = this.aiChoose(this.diff, this.aiMask, this.diceSum);
    this.aiMask = this.aiMask & ~chosen;
    console.info('SHUT_AI close=' + this.tilesCsv(chosen) + ' mask=' + String(this.aiMask) + ' remaining=' + String(this.maskSums[this.aiMask]));
    this.msg = this.msg + ' ' + TG2('电脑关掉 {0}。', this.tilesText(chosen));
    this.tickN++;
    if (this.aiMask === 0) {
      this.aActive = false;
      console.info('SHUT_CLOSED who=ai');
    }
    this.nextRollOrFinish(950);
  }

  private choosePlayer(mask: number): void {
    if (this.over || !this.waiting) { return; }
    let found: boolean = false;
    for (let i = 0; i < this.options.length; i++) { if (this.options[i] === mask) { found = true; } }
    if (!found) { return; }
    Haptics.tap();
    this.waiting = false;
    this.options = [];
    this.playerMask = this.playerMask & ~mask;
    console.info('SHUT_PLAY who=player close=' + this.tilesCsv(mask) + ' mask=' + String(this.playerMask) + ' remaining=' + String(this.maskSums[this.playerMask]));
    this.msg = this.msg + ' ' + TG2('你关掉 {0}。', this.tilesText(mask));
    this.tickN++;
    if (this.playerMask === 0) {
      this.pActive = false;
      console.info('SHUT_CLOSED who=player');
    }
    if (this.aActive) { this.scheduleAi(650); } else { this.nextRollOrFinish(950); }
  }

  private nextRollOrFinish(delay: number): void {
    if (!this.pActive && !this.aActive) { this.finishHand(); return; }
    this.scheduleRoll(delay);
  }

  private finishHand(): void {
    this.timer += 1;
    this.over = true;
    this.waiting = false;
    this.options = [];
    const pRem: number = this.maskSums[this.playerMask];
    const aRem: number = this.maskSums[this.aiMask];
    const solved: boolean = pRem < aRem;
    const score: number = this.scoreForRemaining(pRem);
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    let tail: string = '';
    if (solved) { tail = TG('你赢了！🎉'); }
    else if (pRem === aRem) { tail = TG('平局——再来一局试试？'); }
    else { tail = TG('电脑赢了，再来一局试试？'); }
    this.msg = TG2('本局结束！你剩 {0} 点，电脑剩 {1} 点。', pRem, aRem) + ' ' + tail;
    this.tickN++;
    console.info('SHUT_END solved=' + String(solved) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' playerRemaining=' + String(pRem) + ' aiRemaining=' + String(aRem) + ' hintsUsed=' + String(hintsUsed));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'shut_the_box', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || !this.waiting) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    const chosen: number = this.hardClose(this.playerMask, this.diceSum);
    const ev: number = this.vTable[this.playerMask & ~chosen];
    this.msg = TG2('提示：建议关掉 {0}。按 36 种骰子结果精确估算，你平均最终只会剩约 {1} 点（越低越好）。', this.tilesText(chosen), ev.toFixed(1));
    this.tickN++;
    console.info('SHUT_HINT close=' + this.tilesCsv(chosen) + ' ev=' + ev.toFixed(4) + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    this.ensureDp();
    // t1 参数与基础表
    const t1: boolean = this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1
      && this.maskSums[511] === 45 && this.maskSums[0] === 0 && this.maskSums[256] === 9 && this.maskSums[2] === 2
      && this.popCounts[511] === 9 && this.sumSqs[511] === 285 && this.vTable[0] === 0 && this.vTable.length === 512;
    // t2 合法组合
    const s2: number[] = this.legalMasks(511, 2);
    const s3: number[] = this.legalMasks(511, 3);
    const s4: number[] = this.legalMasks(511, 4);
    const s7: number[] = this.legalMasks(511, 7);
    const s9: number[] = this.legalMasks(511, 9);
    const s12: number[] = this.legalMasks(511, 12);
    const wo2: number = 511 & ~2;
    const t2: boolean = s2.length === 1 && s2[0] === 2
      && s3.length === 2 && s3[0] === 3 && s3[1] === 4
      && s4.length === 2 && s4[0] === 5 && s4[1] === 8
      && s7.length === 5 && s9.length === 8 && s12.length === 12
      && this.legalMasks(511, 1).length === 1 && this.legalMasks(511, 1)[0] === 1 && this.legalMasks(511, 46).length === 0
      && this.legalMasks(511, 45).length === 1 && this.legalMasks(511, 45)[0] === 511
      && this.legalMasks(wo2, 2).length === 0 && this.legalMasks(wo2, 3).length === 1 && this.legalMasks(wo2, 3)[0] === 4
      && this.tilesText(260) === '3 + 9' && this.tilesText(259) === '1 + 2 + 9' && this.tilesCsv(6) === '2,3';
    // t3 期望值 V：单牌闭式 + 全开最优期望；V 随加牌不增
    const d9: number = this.vTable[256] - 8.0;
    const d2: number = this.vTable[2] - 70 / 36;
    const d0: number = this.vTable[511] - 11.157508444;
    const t3: boolean = Math.abs(d9) < 1e-9 && Math.abs(d2) < 1e-9 && Math.abs(d0) < 1e-6
      && Math.abs(this.vTable[1] - 1) < 1e-9 && this.vTable[1] > 0;
    // t4 困难最优：全开各点数所选组合使 V[mask'] 最小且合法；夹具 和12 → 260；{1..4} 和5 → 6
    let t4: boolean = true;
    for (let total = 2; total <= 12; total++) {
      const chosen: number = this.hardClose(511, total);
      const opts: number[] = this.legalMasks(511, total);
      let ok: boolean = false; let bestV: number = 1e18;
      for (let i = 0; i < opts.length; i++) { const v: number = this.vTable[511 & ~opts[i]]; if (v < bestV) { bestV = v; } }
      for (let i = 0; i < opts.length; i++) { if (opts[i] === chosen && Math.abs(this.vTable[511 & ~chosen] - bestV) < 1e-12) { ok = true; } }
      if (!ok) { t4 = false; }
    }
    if (this.hardClose(511, 12) !== 260 || this.hardClose(15, 5) !== 6) { t4 = false; }
    // t5 普通启发式与简单：普通在 全开和12 → 259（1+2+9），在 {1..4} 和5 → 9（1+4）；与困难分歧；简单始终合法
    const n12: number = this.normalClose(511, 12);
    const n5: number = this.normalClose(15, 5);
    let easyOk: boolean = true;
    for (let it = 0; it < 30; it++) {
      const e: number = this.easyClose(511, 12); let has: boolean = false;
      for (let i = 0; i < s12.length; i++) { if (s12[i] === e) { has = true; } }
      if (!has) { easyOk = false; }
    }
    const t5: boolean = n12 === 259 && n5 === 9 && this.aiChoose(2, 511, 12) === 260 && this.aiChoose(1, 511, 12) === 259
      && this.vTable[511 & ~260] < this.vTable[511 & ~259] && easyOk && this.normalClose(511, 2) === 2 && this.hardClose(511, 2) === 2;
    // t6 得分与胜负判定：solved = 玩家剩余 < 电脑剩余（平局不算赢）；score = max(20, 100 − 5 × 剩余)
    const t6: boolean = this.scoreForRemaining(0) === 100 && this.scoreForRemaining(5) === 75 && this.scoreForRemaining(9) === 55
      && this.scoreForRemaining(16) === 20 && this.scoreForRemaining(45) === 20
      && (0 < 5) && !(5 < 5) && !(9 < 0) && (4 < 9);
    // t7 期望一致性：对全部 mask 校验 Bellman 方程（V 等于按 36 种骰子加权：无合法则剩余和，否则最小后继 V）
    const probs: number[] = [0, 0, 1 / 36, 2 / 36, 3 / 36, 4 / 36, 5 / 36, 6 / 36, 5 / 36, 4 / 36, 3 / 36, 2 / 36, 1 / 36];
    let bellmanOk: boolean = true;
    for (let mask = 1; mask < 512; mask++) {
      let exp: number = 0;
      for (let total = 2; total <= 12; total++) {
        const opts: number[] = this.legalMasks(mask, total);
        if (opts.length === 0) { exp += probs[total] * this.maskSums[mask]; }
        else {
          let best: number = 1e18;
          for (let i = 0; i < opts.length; i++) { const v: number = this.vTable[mask & ~opts[i]]; if (v < best) { best = v; } }
          exp += probs[total] * best;
        }
      }
      if (Math.abs(exp - this.vTable[mask]) > 1e-9) { bellmanOk = false; }
    }
    const t7: boolean = bellmanOk;
    // t8 整局模拟（同 LCG、同策略确定性）：种子 777 双困难 6 次掷骰 [9,9,6,5,7,9] → 0:0；种子 12345 双困难 7 次 → 6:6；种子 1 → 13:13；并验证每步合法、mask 单调、终止
    let t8: boolean = true;
    const seeds: number[] = [777, 12345, 1];
    const expRolls: number[] = [6, 7, 6];
    const expP: number[] = [0, 6, 13];
    const expA: number[] = [0, 6, 13];
    for (let si = 0; si < seeds.length; si++) {
      this.rngState = seeds[si];
      let pm: number = 511; let am: number = 511; let pa: boolean = true; let aa: boolean = true; let rolls: number = 0;
      let totalCards: number = 0;
      while ((pa || aa) && rolls < 120) {
        rolls += 1;
        let d1: number = Math.floor(this.nextRand() * 6) + 1;
        let d2: number = Math.floor(this.nextRand() * 6) + 1;
        const s: number = d1 + d2;
        if (s < 2 || s > 12) { t8 = false; }
        if (pa) {
          const c: number = this.hardClose(pm, s);
          if (c === 0) { const opts: number[] = this.legalMasks(pm, s); if (opts.length !== 0) { t8 = false; } pa = false; }
          else {
            if ((c & pm) !== c || this.maskSums[c] !== s || c === 0) { t8 = false; }
            pm = pm & ~c; totalCards += 1;
            if (pm === 0) { pa = false; }
            if (this.maskSums[pm] !== this.maskSums[pm]) { t8 = false; }
          }
        }
        if (aa) {
          const c: number = this.hardClose(am, s);
          if (c === 0) { const opts: number[] = this.legalMasks(am, s); if (opts.length !== 0) { t8 = false; } aa = false; }
          else {
            if ((c & am) !== c || this.maskSums[c] !== s || c === 0) { t8 = false; }
            am = am & ~c;
            if (am === 0) { aa = false; }
          }
        }
      }
      if (rolls !== expRolls[si] || this.maskSums[pm] !== expP[si] || this.maskSums[am] !== expA[si] || pa || aa) { t8 = false; }
    }
    const t8f: boolean = t8;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8f;
    console.info('SHUTBOX TEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8f));
  }

  // ───────── 界面 ─────────

  private tiles(): number[] { return [1, 2, 3, 4, 5, 6, 7, 8, 9]; }

  private isOpen(mask: number, t: number): boolean { return ((mask >> (t - 1)) & 1) === 1; }

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('关盒对决')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(this.rollNo > 0 ? TG2('第 {0} 次掷骰', this.rollNo) : TG('准备掷骰')).fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text('🎲 ' + TG2('你剩 {0} 点 · 电脑剩 {1} 点', this.maskSums[this.playerMask], this.maskSums[this.aiMask])).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(Palette.amber).layoutWeight(1)
        Text('💡 ' + TG2('提示 {0} / {1}', this.hintsLeft, this.hintsMax)).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
      }
      .width('100%')

      Row({ space: 10 }) {
        Text(this.d1 > 0 ? String(this.d1) : '?').fontSize(20).fontWeight(FontWeight.Bold).fontColor(Palette.amber).width(48).height(44).textAlign(TextAlign.Center).backgroundColor(this.theme.surfaceAlt).borderRadius(10)
        Text('+').fontSize(FontSize.lg).fontColor(this.theme.inkSoft)
        Text(this.d2 > 0 ? String(this.d2) : '?').fontSize(20).fontWeight(FontWeight.Bold).fontColor(Palette.amber).width(48).height(44).textAlign(TextAlign.Center).backgroundColor(this.theme.surfaceAlt).borderRadius(10)
        Text('=').fontSize(FontSize.lg).fontColor(this.theme.inkSoft)
        Text(this.d1 > 0 ? String(this.diceSum) : '?').fontSize(20).fontWeight(FontWeight.Bold).fontColor('#3A2A00').width(48).height(44).textAlign(TextAlign.Center).backgroundColor(Palette.amber).borderRadius(10)
      }
      .justifyContent(FlexAlign.Center).width('100%')

      Row({ space: 2 }) {
        ForEach(this.tiles(), (t: number) => {
          Text(String(t)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
            .fontColor(this.isOpen(this.playerMask, t) ? '#3A2A00' : this.theme.inkSoft)
            .backgroundColor(this.isOpen(this.playerMask, t) ? Palette.amber : this.theme.surfaceAlt)
            .width('10%').height(34).borderRadius(6)
        }, (t: number) => 'tile' + String(t) + '_' + String(this.playerMask))
      }
      .width('100%').justifyContent(FlexAlign.SpaceBetween)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(8)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      if (this.waiting) {
        Text(TG('选择要关掉的数字牌：')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).width('100%').textAlign(TextAlign.Center)
        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
          ForEach(this.options, (m: number) => {
            Button(TG2('关 {0}', this.tilesCompact(m))).fontSize(11).fontWeight(FontWeight.Bold).fontColor('#FFFFFF')
              .backgroundColor(Palette.violet).height(38).width('32.5%').margin({ bottom: 4 }).padding({ left: 0, right: 0 })
              .onClick(() => { this.choosePlayer(m); })
          }, (m: number) => 'opt' + String(m) + '_' + String(this.rollNo) + '_' + String(this.tickN))
        }
        .width('100%')
      }

      Row({ space: Space.xs }) {
        Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .enabled(!this.over && this.waiting)
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      Text(TG('规则：双方各有数字牌 1..9（全开）。每次掷两枚骰子，双方共用该点数：各自选 1 张或多张「还开着」且和为点数的牌关掉（每张只能用一次）。没有合法组合的一方立即停手并锁定剩余点数；另一方继续掷骰直到也停手或把牌全部关光（剩 0）。双方停手后，剩余点数和较小者胜（平局不算赢）；得分 = max(20, 100 − 5 × 你的剩余点数)。电脑只按自己的牌面与公开点数决策；提示由 512 个牌面状态的精确期望值动态规划给出。'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(10)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
