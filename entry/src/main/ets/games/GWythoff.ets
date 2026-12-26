/**
 * 威佐夫博弈 / Wythoff's Game（第 421 款，数学·组合博弈）
 *
 * 规则：两堆石子初始分别 a、b 颗。轮到的一方必须走一步：
 *   ① 从 A 堆取走任意正数颗（1..a）；② 从 B 堆取走任意正数颗（1..b）；③ 从两堆同时取走相同颗数（1..min(a,b)）。
 *   拿到最后一颗石子者胜（拿光两堆的那一步即获胜）。没有和棋；轮到某人时两堆为 (0,0) 表示对手刚拿光，已判负（本作里由“拿光者立即获胜”在落子时结算）。
 * 必败态（P 位）：较小者 = ⌊|a−b| × φ⌋，φ = (1+√5)/2 ≈ 1.618033988749895；P 位为 (0,0),(1,2),(3,5),(4,7),(6,10),(8,13),(9,15),(11,18),(12,20),(14,23),(16,26)…
 *   从任一 N 位（非 P 位）一定存在一步走到 P 位；从 P 位走的任何一步都会回到 N 位。用 DP 表 win[a][b] 与公式双重校验。
 * 难度（GameDiff.of('wythoff')）：简单 (5,8) / AI 随机合法着 / 提示 3 次；普通 (9,14) / AI 贪心（能赢立刻赢，否则优先不送“相等/单堆”局面的最大取子着）/ 提示 2 次；困难 (13,21) / AI 完美（硬核每步走到 P 位；自己处于 P 位时用普通策略尽力抵抗）/ 提示 1 次。
 * AI 提示：若当前是 N 位，给出制胜着法并解释“把局面变成必败态 (na, nb)：较小者 = ⌊差×φ⌋”；若当前是 P 位，说明已是必败态、完美对手下无必胜着；提示用尽复用旧文案。
 * 自测 WYTHOFFTEST t1..t8；日志 WYTHOFF_START / PLAYER / AI / HINT / END。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';

@Component
export struct GWythoff {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private a: number = 13;
  @State private b: number = 21;
  @State private mode: number = 2; // 0 从 A 堆取 / 1 从 B 堆取 / 2 两堆同样多
  @State private takeK: number = 1;
  @State private hintsMax: number = 1;
  @State private hintsLeft: number = 1;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;
  @State private turn: number = 0; // 0 玩家 1 电脑思考
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private tickN: number = 0;

  private diff: number = 2;
  private takenByPlayer: number = 0;
  private aiToken: number = 0;
  private startedAt: number = 0;
  private winTbl: boolean[][] = [];
  private testing: boolean = false;

  aboutToAppear(): void {
    console.info('LANGBG game=wythoff lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('wythoff');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('wythoff');
    console.info('RULESINTRO game=wythoff plays=' + String(ProgressStore.playsOf('wythoff')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.buildTable();
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 参数与基础 ─────────

  private initA(diff: number): number { return diff <= 0 ? 5 : (diff === 1 ? 9 : 13); }
  private initB(diff: number): number { return diff <= 0 ? 8 : (diff === 1 ? 14 : 21); }
  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private moveCodes(a: number, b: number): string[] {
    const out: string[] = [];
    for (let k = 1; k <= a; k++) { out.push('A' + String(k)); }
    for (let k = 1; k <= b; k++) { out.push('B' + String(k)); }
    const mn: number = a < b ? a : b;
    for (let k = 1; k <= mn; k++) { out.push('C' + String(k)); }
    return out;
  }

  private isLegal(a: number, b: number, code: string): boolean {
    if (code.length < 2) { return false; }
    const kind: string = code.charAt(0);
    const k: number = parseInt(code.substring(1), 10);
    if (!(k >= 1)) { return false; }
    if (kind === 'A') { return k <= a; }
    if (kind === 'B') { return k <= b; }
    if (kind === 'C') { return k <= (a < b ? a : b); }
    return false;
  }

  /** 执行着法，返回 [新 a, 新 b] */
  private applyMove(a: number, b: number, code: string): number[] {
    const kind: string = code.charAt(0);
    const k: number = parseInt(code.substring(1), 10);
    if (kind === 'A') { return [a - k, b]; }
    if (kind === 'B') { return [a, b - k]; }
    return [a - k, b - k];
  }

  private scoreOf(solved: boolean, taken: number): number { return solved ? 100 : taken; }

  // ───────── DP 与公式 ─────────

  private buildTable(): void {
    const N: number = 24;
    const tbl: boolean[][] = [];
    for (let i = 0; i <= N; i++) {
      const row: boolean[] = [];
      for (let j = 0; j <= N; j++) { row.push(false); }
      tbl.push(row);
    }
    for (let x = 0; x <= N; x++) {
      for (let y = 0; y <= N; y++) {
        let w: boolean = false;
        if (!(x === 0 && y === 0)) {
          for (let k = 1; k <= x && !w; k++) { if (!tbl[x - k][y]) { w = true; } }
          for (let k = 1; k <= y && !w; k++) { if (!tbl[x][y - k]) { w = true; } }
          const mn: number = x < y ? x : y;
          for (let k = 1; k <= mn && !w; k++) { if (!tbl[x - k][y - k]) { w = true; } }
        }
        tbl[x][y] = w;
      }
    }
    this.winTbl = tbl;
  }

  private winOf(a: number, b: number): boolean { return this.winTbl[a][b]; }

  /** 黄金比例 P 位公式：较小者 = floor(差 × φ) */
  private isPFormula(a: number, b: number): boolean {
    const lo: number = a < b ? a : b;
    const hi: number = a < b ? b : a;
    return lo === Math.floor((hi - lo) * 1.618033988749895);
  }

  // ───────── AI ─────────

  /** 困难：若存在走到 P 位的着法，取枚举顺序中第一手；否则（自己已在 P 位）用普通策略尽力周旋 */
  private hardMove(a: number, b: number): string {
    const codes: string[] = this.moveCodes(a, b);
    for (let i = 0; i < codes.length; i++) {
      const r: number[] = this.applyMove(a, b, codes[i]);
      if (!this.winOf(r[0], r[1])) { return codes[i]; }
    }
    return this.normalMove(a, b);
  }

  /** 普通：能立即拿光就赢；否则在“不把相等两堆/单堆留给对手”的安全着里挑取子最多的一手（贪心，非完美）；无安全着时取子最多 */
  private normalMove(a: number, b: number): string {
    if (a === b && a > 0) { return 'C' + String(a); }
    if (a === 0 && b > 0) { return 'B' + String(b); }
    if (b === 0 && a > 0) { return 'A' + String(a); }
    const codes: string[] = this.moveCodes(a, b);
    let bestSafe: string = '';
    let bestSafeRem: number = -1;
    let bestAny: string = '';
    let bestAnyRem: number = -1;
    for (let i = 0; i < codes.length; i++) {
      const r: number[] = this.applyMove(a, b, codes[i]);
      const na: number = r[0];
      const nb: number = r[1];
      const rem: number = a + b - na - nb;
      if (rem > bestAnyRem) { bestAny = codes[i]; bestAnyRem = rem; }
      const unsafe: boolean = (na === nb && na > 0) || (na === 0 && nb > 0) || (nb === 0 && na > 0);
      if (!unsafe && rem > bestSafeRem) { bestSafe = codes[i]; bestSafeRem = rem; }
    }
    if (bestSafe !== '') { return bestSafe; }
    return bestAny;
  }

  /** 简单：在所有合法着法中均匀随机 */
  private easyMove(a: number, b: number): string {
    const codes: string[] = this.moveCodes(a, b);
    if (codes.length === 0) { return ''; }
    let idx: number = Math.floor(Math.random() * codes.length);
    if (idx < 0) { idx = 0; }
    if (idx >= codes.length) { idx = codes.length - 1; }
    return codes[idx];
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.diff = GameDiff.of('wythoff');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.a = this.initA(this.diff);
    this.b = this.initB(this.diff);
    this.mode = (this.a > 0 && this.b > 0) ? 2 : (this.a > 0 ? 0 : 1);
    this.takeK = 1;
    this.turn = 0;
    this.over = false;
    this.takenByPlayer = 0;
    this.aiToken++;
    this.msg = TG2('两堆石子各有 {0} 颗与 {1} 颗。每次可从一堆取走任意正数颗，或从两堆同时取走相同颗数；拿到最后一颗石子者胜。轮到你了！', this.a, this.b);
    this.startedAt = Date.now();
    this.tickN++;
    console.info('WYTHOFF_START diff=' + String(this.diff) + ' a=' + String(this.a) + ' b=' + String(this.b) + ' hints=' + String(this.hintsMax));
  }

  private maxFor(m: number): number {
    if (m === 0) { return this.a; }
    if (m === 1) { return this.b; }
    return this.a < this.b ? this.a : this.b;
  }

  private syncMode(): void {
    this.takeK = 1;
    if (this.a > 0 && this.b > 0) { this.mode = 2; }
    else if (this.a > 0) { this.mode = 0; }
    else if (this.b > 0) { this.mode = 1; }
    else { this.mode = 2; }
  }

  private selectMode(m: number): void {
    if (this.turn !== 0 || this.over) { return; }
    if (m !== 0 && m !== 1 && m !== 2) { return; }
    if (this.maxFor(m) < 1) { return; }
    Haptics.tap();
    this.mode = m;
    this.takeK = 1;
    this.tickN++;
  }

  private decK(): void {
    if (this.turn !== 0 || this.over) { return; }
    if (this.takeK > 1) { Haptics.tap(); this.takeK -= 1; this.tickN++; }
  }

  private incK(): void {
    if (this.turn !== 0 || this.over) { return; }
    if (this.takeK < this.maxFor(this.mode)) { Haptics.tap(); this.takeK += 1; this.tickN++; }
  }

  private descOf(code: string): string {
    if (code.length < 2) { return code; }
    const kind: string = code.charAt(0);
    const k: number = parseInt(code.substring(1), 10);
    if (kind === 'A') { return TG2('从 {0} 堆取 {1} 颗', 'A', k); }
    if (kind === 'B') { return TG2('从 {0} 堆取 {1} 颗', 'B', k); }
    return TG2('两堆各取 {0} 颗', k);
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.tickN++;
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    const a: number = this.a;
    const b: number = this.b;
    if (this.winOf(a, b)) {
      const code: string = this.hardMove(a, b);
      const r: number[] = this.applyMove(a, b, code);
      this.msg = TG4('提示：{0}，把局面变成必败态 ({1}, {2})：两堆中较小者 = ⌊差 × φ⌋ 时轮到谁谁被动（φ≈1.618）。', this.descOf(code), r[0], r[1]);
      console.info('WYTHOFF_HINT win=true code=' + code + ' piles=' + String(r[0]) + ',' + String(r[1]) + ' hintsLeft=' + String(this.hintsLeft));
    } else {
      this.msg = TG2('提示：当前 ({0}, {1}) 是必败态——两堆中较小者 = ⌊差 × φ⌋（φ≈1.618）。完美对手下已无必胜着，不过可以挑一步尽力周旋。', a, b);
      console.info('WYTHOFF_HINT win=false piles=' + String(a) + ',' + String(b) + ' hintsLeft=' + String(this.hintsLeft));
    }
    this.tickN++;
  }

  private playerTake(): void {
    if (this.turn !== 0 || this.over) { return; }
    const m: number = this.mode;
    const k: number = this.takeK;
    if (this.maxFor(m) < 1 || k < 1 || k > this.maxFor(m)) { return; }
    Haptics.tap();
    const code: string = (m === 0 ? 'A' : (m === 1 ? 'B' : 'C')) + String(k);
    const r: number[] = this.applyMove(this.a, this.b, code);
    const na: number = r[0];
    const nb: number = r[1];
    this.takenByPlayer += (m === 2 ? 2 * k : k);
    this.a = na;
    this.b = nb;
    this.tickN++;
    console.info('WYTHOFF_PLAYER diff=' + String(this.diff) + ' code=' + code + ' piles=' + String(na) + ',' + String(nb) + ' taken=' + String(this.takenByPlayer));
    if (na === 0 && nb === 0) {
      this.over = true;
      this.turn = 0;
      this.msg = TG('漂亮！你拿走了最后的石子，赢了电脑！');
      this.tickN++;
      this.finish(true);
      return;
    }
    this.syncMode();
    this.turn = 1;
    this.msg = TG2('你：{0}。电脑思考中…', this.descOf(code));
    this.tickN++;
    const tk: number = ++this.aiToken;
    setTimeout(() => { if (tk === this.aiToken) { this.aiPlay(); } }, 600);
  }

  private aiPlay(): void {
    if (this.over || this.turn !== 1) { return; }
    let code: string = '';
    if (this.diff <= 0) { code = this.easyMove(this.a, this.b); }
    else if (this.diff === 1) { code = this.normalMove(this.a, this.b); }
    else { code = this.hardMove(this.a, this.b); }
    if (code === '' || !this.isLegal(this.a, this.b, code)) {
      if (this.a > 0) { code = 'A1'; }
      else if (this.b > 0) { code = 'B1'; }
      else { return; }
    }
    const r: number[] = this.applyMove(this.a, this.b, code);
    const na: number = r[0];
    const nb: number = r[1];
    this.a = na;
    this.b = nb;
    this.tickN++;
    console.info('WYTHOFF_AI diff=' + String(this.diff) + ' code=' + code + ' piles=' + String(na) + ',' + String(nb));
    if (na === 0 && nb === 0) {
      this.over = true;
      this.turn = 0;
      this.msg = TG2('电脑：{0}，拿走了最后的石子。你输了这一局。', this.descOf(code));
      this.tickN++;
      this.finish(false);
      return;
    }
    this.syncMode();
    this.turn = 0;
    this.msg = TG2('电脑：{0}。现在轮到你了，两堆还有 ({1}, {2}) 颗。', this.descOf(code), na, nb);
    this.tickN++;
  }

  private finish(solved: boolean): void {
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const score: number = this.scoreOf(solved, this.takenByPlayer);
    if (this.testing) { return; }
    console.info('WYTHOFFEND solved=' + String(solved) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' taken=' + String(this.takenByPlayer) + ' hintsUsed=' + String(hintsUsed));
    LanRace.noteDone();
    const res: GameResult = { gameId: 'wythoff', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    // t1 三档初始盘面与提示次数
    const t1: boolean = this.initA(0) === 5 && this.initB(0) === 8 && this.initA(1) === 9 && this.initB(1) === 14
      && this.initA(2) === 13 && this.initB(2) === 21 && this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1;
    // t2 公式与 DP 全表交叉验证（0..21），并核对已知 P/N 位
    let cross: boolean = true;
    for (let a = 0; a <= 21; a++) {
      for (let b = 0; b <= 21; b++) {
        if (this.isPFormula(a, b) !== !this.winOf(a, b)) { cross = false; }
      }
    }
    const t2: boolean = cross && !this.winOf(0, 0) && !this.winOf(1, 2) && !this.winOf(3, 5) && !this.winOf(4, 7)
      && !this.winOf(6, 10) && !this.winOf(8, 13) && !this.winOf(12, 20)
      && this.winOf(5, 8) && this.winOf(9, 14) && this.winOf(13, 21) && this.winOf(5, 5) && this.winOf(4, 4);
    // t3 着法合法性、执行与枚举
    const r1: number[] = this.applyMove(5, 8, 'A2');
    const r2: number[] = this.applyMove(5, 8, 'B3');
    const r3: number[] = this.applyMove(5, 8, 'C4');
    const t3: boolean = r1[0] === 3 && r1[1] === 8 && r2[0] === 5 && r2[1] === 5 && r3[0] === 1 && r3[1] === 4
      && this.isLegal(5, 8, 'A5') && !this.isLegal(5, 8, 'A6') && !this.isLegal(5, 8, 'B9') && !this.isLegal(5, 8, 'C6')
      && !this.isLegal(5, 8, 'A0') && this.isLegal(5, 8, 'B3') && this.isLegal(5, 8, 'C5') && !this.isLegal(5, 8, 'X1')
      && this.moveCodes(1, 2).length === 4;
    // t4 DP 关键值
    const t4: boolean = !this.winOf(0, 0) && this.winOf(0, 5) && this.winOf(5, 5) && !this.winOf(1, 2)
      && !this.winOf(3, 5) && this.winOf(4, 4) && this.winOf(13, 21) && this.winOf(5, 8) && this.winOf(9, 14);
    // t5 困难 AI：从任何 N 位一步走到 P 位；从 P 位走出合法着且必回 N 位；核首着
    let hardOk: boolean = true;
    for (let a = 0; a <= 21; a++) {
      for (let b = 0; b <= 21; b++) {
        if (a === 0 && b === 0) { continue; }
        const code: string = this.hardMove(a, b);
        if (!this.isLegal(a, b, code)) { hardOk = false; continue; }
        const r: number[] = this.applyMove(a, b, code);
        if (this.winOf(a, b)) {
          if (this.winOf(r[0], r[1])) { hardOk = false; }
        } else {
          if (!this.winOf(r[0], r[1])) { hardOk = false; }
        }
      }
    }
    const t5: boolean = hardOk && this.hardMove(5, 8) === 'B5' && this.hardMove(9, 14) === 'C1' && this.hardMove(13, 21) === 'B13'
      && this.hardMove(5, 5) === 'A2';
    // t6 普通 AI：立即制胜、贪心安全着与无安全着时的兜底；并确认它并非完美（(5,8) 会留 N 位给对手）
    const nr1: number[] = this.applyMove(5, 8, this.normalMove(5, 8));
    const nr2: number[] = this.applyMove(9, 14, this.normalMove(9, 14));
    const nr3: number[] = this.applyMove(13, 21, this.normalMove(13, 21));
    const t6: boolean = this.normalMove(4, 4) === 'C4' && this.normalMove(5, 5) === 'C5' && this.normalMove(0, 6) === 'B6'
      && this.normalMove(6, 0) === 'A6' && this.normalMove(5, 8) === 'C4' && this.normalMove(9, 14) === 'C8'
      && this.normalMove(13, 21) === 'C12' && this.normalMove(1, 2) === 'B2'
      && nr1[0] === 1 && nr1[1] === 4 && nr2[0] === 1 && nr2[1] === 6 && nr3[0] === 1 && nr3[1] === 9
      && this.winOf(nr1[0], nr1[1]);
    // t7 简单 AI：随机返回值总是合法且减少石子；(0,0) 无着
    let easyOk: boolean = true;
    const eA: number[] = [5, 1, 3, 0];
    const eB: number[] = [8, 2, 3, 6];
    for (let s = 0; s < 4; s++) {
      for (let i = 0; i < 25; i++) {
        const a: number = eA[s];
        const b: number = eB[s];
        const code: string = this.easyMove(a, b);
        if (!this.isLegal(a, b, code)) { easyOk = false; continue; }
        const r: number[] = this.applyMove(a, b, code);
        if (r[0] < 0 || r[1] < 0 || r[0] + r[1] >= a + b) { easyOk = false; }
      }
    }
    const t7: boolean = easyOk && this.easyMove(0, 0) === '';
    // t8 提示/计分辅助：胜势的制胜着与硬核相同、必败态无制胜着；得分规则
    const t8: boolean = this.winOf(13, 21) && this.hardMove(13, 21) === 'B13' && !this.winOf(12, 20)
      && this.isPFormula(12, 20) && !this.isPFormula(13, 21)
      && this.scoreOf(true, 3) === 100 && this.scoreOf(false, 12) === 12 && this.scoreOf(false, 0) === 0;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('WYTHOFFTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 界面 ─────────

  private modeLabel(m: number): string {
    if (m === 0) { return TG('A 堆'); }
    if (m === 1) { return TG('B 堆'); }
    return TG('两堆');
  }

  private modes(): number[] { return [0, 1, 2]; }

  private pileBg(): string { return this.theme.surfaceAlt; }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC752：语言文化背景推广批次2——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC745：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC727：豆包CLI原生原创水粉插画《紫橙小青蛙分拣紫金两堆圆石》。仅已读紧凑态放按钮下作纯装饰；无文字/点击/判定，展开规则时隐藏，不改变玩法/计分/AI/存档。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.wythoff_frog_pebbles_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('威佐夫博弈')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Text(TG2('剩余 {0} 颗', this.a + this.b)).fontSize(FontSize.sm).fontColor(Palette.amber)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(this.turn === 0 ? ('🪨 ' + TG('你的回合')) : ('🤖 ' + TG('电脑思考中…'))).fontSize(FontSize.xs).fontColor(this.theme.inkSoft).layoutWeight(1)
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%').textAlign(TextAlign.Center)

      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
          Text(TG('A 堆')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
          Text(String(this.a)).fontSize(46).fontWeight(FontWeight.Bold).fontColor(this.a > 0 ? Palette.violet : this.theme.inkSoft)
        }
        .layoutWeight(1).padding({ top: 8, bottom: 8 }).backgroundColor(this.pileBg()).borderRadius(14)

        Column({ space: 2 }) {
          Text(TG('B 堆')).fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
          Text(String(this.b)).fontSize(46).fontWeight(FontWeight.Bold).fontColor(this.b > 0 ? Palette.violet : this.theme.inkSoft)
        }
        .layoutWeight(1).padding({ top: 8, bottom: 8 }).backgroundColor(this.pileBg()).borderRadius(14)
      }
      .width('100%')

      Row({ space: Space.xs }) {
        ForEach(this.modes(), (m: number) => {
          Button(this.modeLabel(m)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
            .backgroundColor(this.mode === m ? Palette.violet : this.theme.surfaceAlt)
            .fontColor(this.mode === m ? '#FFFFFF' : this.theme.ink)
            .height(40).layoutWeight(1).padding({ left: 2, right: 2 })
            .enabled(this.turn === 0 && !this.over && this.maxFor(m) >= 1)
            .onClick(() => { this.selectMode(m); })
        }, (m: number) => 'mode' + String(m))
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Button('−').fontSize(FontSize.md).fontWeight(FontWeight.Bold).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink)
          .height(42).width(46).padding({ left: 0, right: 0 })
          .enabled(this.turn === 0 && !this.over && this.takeK > 1)
          .onClick(() => { this.decK(); })
        Text(TG2('取 {0} 颗', this.takeK)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .layoutWeight(1).textAlign(TextAlign.Center)
        Button('＋').fontSize(FontSize.md).fontWeight(FontWeight.Bold).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink)
          .height(42).width(46).padding({ left: 0, right: 0 })
          .enabled(this.turn === 0 && !this.over && this.takeK < this.maxFor(this.mode))
          .onClick(() => { this.incK(); })
        Button(TG('取走')).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).backgroundColor(Palette.violet).fontColor('#FFFFFF')
          .height(42).layoutWeight(1.1).padding({ left: 2, right: 2 })
          .enabled(this.turn === 0 && !this.over && this.maxFor(this.mode) >= 1)
          .onClick(() => { this.playerTake(); })
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .padding({ left: 2, right: 2 })
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .enabled(!this.over && this.turn === 0)
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(38).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')

      if (this.showHelp) {
        Text(TG('规则：两堆石子，每次可从一堆取走任意正数颗，或从两堆同时取走相同颗数；拿到最后一颗石子者胜。困难电脑每步都会把局面交回必败态（较小者 = ⌊差×φ⌋），想赢就得每步也交回必败态。'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(5)
      }


          }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.lg })
    .alignItems(HorizontalAlign.Center)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .align(Alignment.Center)
    }
    .width('100%').height('100%')
  }
}
