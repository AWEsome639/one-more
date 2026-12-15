/**
 * 快艇骰子 / Yahtzee（第 404 款）—— 骰子计分经典（牌类·骰子·聚会）
 *
 * 规则（标准 13 类计分）：
 *  · 双方各 13 回合；每回合最多掷骰 3 次：第一次掷 5 颗，之后可点骰子「保留」，只重掷未保留的；
 *  · 掷完（1～3 次后）必须选一类尚未记分的格子填分：
 *    上区 一点..六点＝该点数骰子之和（上区合计 ≥63 奖 35）；
 *    下区 三条＝有 3 颗相同则 5 颗之和（否则 0）；四条＝有 4 颗相同则 5 颗之和；葫芦＝3+2 共 25；
 *    小顺＝含 4 连（1-4/2-5/3-6）30；大顺＝1-5 或 2-6 共 40；快艇＝5 颗相同 50；机会＝5 颗之和；
 *  · 未满足条件的下区格记 0 分；13 格都填完、双方总分高者胜（相等和棋）。
 *  （简化：额外快艇不设 Joker 奖励规则，按选格填分即可。）
 *
 * 玩家先手；AI 对手按「出现最多的点数 / 顺子」保留策略加 3 次掷骰后挑最高分格。
 * 自测：YAHTZEETEST（各类计分、上区奖励门槛、总分比较、保留不重掷、类别表、难度路由）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const CATS: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12];
const DICE_IDX: number[] = [0, 1, 2, 3, 4];
const UPPER_BONUS_AT: number = 63;
const UPPER_BONUS: number = 35;

@Component
export struct GYahtzee {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private dice: number[] = [1, 2, 3, 4, 5];
  @State private keep: boolean[] = [false, false, false, false, false];
  @State private rollsLeft: number = 3;
  @State private turn: number = 0;            // 0 玩家 / 1 AI
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private pScore: number[] = [];
  @State private aScore: number[] = [];
  @State private tickN: number = 0;

  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private aiDice: number[] = [];

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.startedAt = Date.now();
    // 联机不跑本地自测（自测会 reset 并改写联机状态；）
    if (!LanMatch.isActive()) { setTimeout(() => { this.runSelfTest(); }, 80); }
  }

  onRestart(): void { this.cancelAi(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  /** 我方回合索引（0 先手/host；1 后手/AI 或联机客机）——与本地 turn 同一套 0/1 编码 */
  private myTurnIndex(): number {
    if (!LanMatch.isActive()) { return 0; }
    return LanMatch.mySide() === Side.HOST ? 0 : 1;
  }

  private isMyTurn(): boolean {
    if (this.over) { return false; }
    if (LanMatch.isActive()) { return LanMatch.myTurn() && this.turn === this.myTurnIndex(); }
    return this.turn === 0;
  }

  // ───────── 计分（纯函数） ─────────

  private count(d: number[], face: number): number {
    let n: number = 0;
    for (let i = 0; i < 5; i++) { if (d[i] === face) { n++; } }
    return n;
  }

  private sum(d: number[]): number {
    let n: number = 0;
    for (let i = 0; i < 5; i++) { n += d[i]; }
    return n;
  }

  private maxCount(d: number[]): number {
    let m: number = 0;
    for (let f = 1; f <= 6; f++) {
      const c: number = this.count(d, f);
      if (c > m) { m = c; }
    }
    return m;
  }

  private hasStraight(d: number[], len: number): boolean {
    for (let start = 1; start + len - 1 <= 6; start++) {
      let ok: boolean = true;
      for (let f = start; f < start + len; f++) {
        if (this.count(d, f) === 0) { ok = false; break; }
      }
      if (ok) { return true; }
    }
    return false;
  }

  /** cat 0..5 一点..六点；6 三条 7 四条 8 葫芦 9 小顺 10 大顺 11 快艇 12 机会 */
  private scoreFor(cat: number, d: number[]): number {
    if (cat < 6) { return this.count(d, cat + 1) * (cat + 1); }
    if (cat === 6) { return this.maxCount(d) >= 3 ? this.sum(d) : 0; }
    if (cat === 7) { return this.maxCount(d) >= 4 ? this.sum(d) : 0; }
    if (cat === 8) {
      let has3: boolean = false;
      let has2: boolean = false;
      for (let f = 1; f <= 6; f++) {
        const c: number = this.count(d, f);
        if (c === 3) { has3 = true; }
        if (c === 2) { has2 = true; }
      }
      return (has3 && has2) ? 25 : 0;
    }
    if (cat === 9) { return this.hasStraight(d, 4) ? 30 : 0; }
    if (cat === 10) { return this.hasStraight(d, 5) ? 40 : 0; }
    if (cat === 11) { return this.maxCount(d) === 5 ? 50 : 0; }
    return this.sum(d);
  }

  private upperSum(sc: number[]): number {
    let n: number = 0;
    for (let i = 0; i < 6; i++) { if (sc[i] > 0) { n += sc[i]; } }
    return n;
  }

  private total(sc: number[]): number {
    let n: number = this.upperSum(sc) >= UPPER_BONUS_AT ? UPPER_BONUS : 0;
    for (let i = 0; i < 13; i++) { if (sc[i] > 0) { n += sc[i]; } }
    return n;
  }

  private filledCount(sc: number[]): number {
    let n: number = 0;
    for (let i = 0; i < 13; i++) { if (sc[i] >= 0) { n++; } }
    return n;
  }

  private catName(cat: number): string {
    if (cat === 0) { return TG('一点'); }
    if (cat === 1) { return TG('二点'); }
    if (cat === 2) { return TG('三点'); }
    if (cat === 3) { return TG('四点'); }
    if (cat === 4) { return TG('五点骰'); }
    if (cat === 5) { return TG('六点骰'); }
    if (cat === 6) { return TG('三条'); }
    if (cat === 7) { return TG('四条'); }
    if (cat === 8) { return TG('葫芦'); }
    if (cat === 9) { return TG('小顺'); }
    if (cat === 10) { return TG('大顺'); }
    if (cat === 11) { return TG('快艇'); }
    return TG('机会格');
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cancelAi();
    this.dice = [1, 2, 3, 4, 5];
    this.keep = [false, false, false, false, false];
    this.rollsLeft = 3;
    this.turn = 0;
    if (LanMatch.isActive()) { LanMatch.setTurn(Side.HOST); } // 重置一律回到房主先手
    this.over = false;
    const e: number[] = [];
    for (let i = 0; i < 13; i++) { e.push(-1); }
    this.pScore = e.slice();
    this.aScore = e.slice();
    this.msg = (LanMatch.isActive() && this.myTurnIndex() === 1)
      ? TG('轮到对手') : TG('你先来：点「掷骰」开始（每回合最多 3 次）');
    this.tickN++;
  }

  private rollDice(): void {
    if (!this.isMyTurn() || this.rollsLeft <= 0) { return; }
    const nd: number[] = [];
    for (let i = 0; i < 5; i++) {
      if (this.keep[i]) { nd.push(this.dice[i]); } else { nd.push(1 + Math.floor(Math.random() * 6)); }
    }
    this.dice = nd;
    this.rollsLeft = this.rollsLeft - 1;
    this.msg = this.rollsLeft > 0 ? TG('可点骰子保留（紫色），再掷或选一类计分') : TG('不能再掷了：请选择要计分的一类');
    if (this.rollsLeft === 0) { this.keep = [false, false, false, false, false]; }
    Haptics.tap();
    this.tickN++;
  }

  private toggleKeep(i: number): void {
    if (!this.isMyTurn() || this.rollsLeft === 3 || this.rollsLeft === 0) { return; }
    const nk: boolean[] = this.keep.slice();
    nk[i] = !nk[i];
    this.keep = nk;
    this.tickN++;
  }

  private chooseCat(cat: number): void {
    if (!this.isMyTurn()) { return; }
    if (this.rollsLeft === 3) { this.msg = TG('先点「掷骰」再计分'); this.tickN++; return; }
    if (this.pScore[cat] >= 0) { this.msg = TG('这一格已经记过分了'); this.tickN++; return; }
    const sc: number = this.scoreFor(cat, this.dice);
    const ns: number[] = this.pScore.slice();
    ns[cat] = sc;
    this.pScore = ns;
    this.msg = TG('你选了') + ' ' + this.catName(cat) + ' +' + String(sc);
    if (LanMatch.isActive()) {
      if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
      const mv: string = this.encodeMove(cat, this.dice);
      console.info('YNET send=' + mv);
      LanMatch.record(mv);
    }
    Haptics.tap();
    this.tickN++;
    if (LanMatch.isActive()) {
      this.afterLanScored(this.myTurnIndex());
    } else {
      this.afterScore(0);
    }
  }

  /** 联机：我方计分后的收尾（不调 AI；把本地回合切给对方，等对方回手） */
  private afterLanScored(moverIdx: number): void {
    if (this.filledCount(this.pScore) === 13 && this.filledCount(this.aScore) === 13) {
      this.finish();
      return;
    }
    this.keep = [false, false, false, false, false];
    this.turn = 1 - moverIdx;
    this.msg = this.turn === this.myTurnIndex() ? TG('轮到你了：点「掷骰」开始') : TG('轮到对手');
    this.tickN++;
  }

  /** 联机协议：s<类别 0..12>-<五颗骰面数字>（接收方用同一 scoreFor 复算，不信任对方报的分数） */
  private encodeMove(cat: number, d: number[]): string {
    return 's' + String(cat) + '-' + String(d[0]) + String(d[1]) + String(d[2]) + String(d[3]) + String(d[4]);
  }

  private applyRemote(d: string): void {
    console.info('YNET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    if (!d.startsWith('s')) { return; }
    const body: string = d.substring(1);
    const dash: number = body.indexOf('-');
    if (dash <= 0) { return; }
    const cat: number = Number.parseInt(body.substring(0, dash), 10);
    const ds: string = body.substring(dash + 1);
    if (isNaN(cat) || cat < 0 || cat >= 13 || ds.length !== 5) { return; }
    const mover: number = this.turn;
    if (mover === this.myTurnIndex()) { return; }
    const dices: number[] = [];
    for (let i = 0; i < 5; i++) {
      const v: number = Number.parseInt(ds.charAt(i), 10);
      if (isNaN(v) || v < 1 || v > 6) { return; }
      dices.push(v);
    }
    if (this.aScore[cat] >= 0) { return; }
    const sc: number = this.scoreFor(cat, dices);
    const ns: number[] = this.aScore.slice();
    ns[cat] = sc;
    this.aScore = ns;
    this.dice = dices.slice();
    this.keep = [false, false, false, false, false];
    this.rollsLeft = 3;
    Haptics.tap();
    this.tickN++;
    if (this.filledCount(this.pScore) === 13 && this.filledCount(this.aScore) === 13) {
      this.finish();
      return;
    }
    this.turn = 1 - mover;
    this.msg = this.turn === this.myTurnIndex()
      ? TG('轮到你了：点「掷骰」开始')
      : (TG('对手') + ' ' + this.catName(cat) + ' +' + String(sc));
    this.tickN++;
  }

  private afterScore(who: number): void {
    if (this.filledCount(this.pScore) === 13 && this.filledCount(this.aScore) === 13) {
      this.finish();
      return;
    }
    if (who === 0) {
      this.turn = 1;
      this.keep = [false, false, false, false, false];
      this.scheduleAi(450);
    } else {
      this.turn = 0;
      this.rollsLeft = 3;
      this.keep = [false, false, false, false, false];
      this.msg = TG('轮到你了：点「掷骰」开始');
      this.tickN++;
    }
  }

  private scheduleAi(delay: number): void {
    if (this.testing || this.over || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  // ───────── AI ─────────

  /** 出现最多的点数（并列取大） */
  private modeFace(d: number[]): number {
    let best: number = 1;
    let bc: number = 0;
    for (let f = 1; f <= 6; f++) {
      const c: number = this.count(d, f);
      if (c >= bc) { bc = c; best = f; }
    }
    return best;
  }

  /** 最长连续段里包含的点数集合（用于顺子保留） */
  private bestRunDice(d: number[], len: number): boolean[] {
    const keep: boolean[] = [false, false, false, false, false];
    for (let start = 1; start + len - 1 <= 6; start++) {
      let ok: boolean = true;
      for (let f = start; f < start + len; f++) { if (this.count(d, f) === 0) { ok = false; break; } }
      if (ok) {
        for (let i = 0; i < 5; i++) {
          if (d[i] >= start && d[i] < start + len) { keep[i] = true; }
        }
        return keep;
      }
    }
    return keep;
  }

  private aiKeep(d: number[]): boolean[] {
    const unused: number[] = [];
    for (let c = 0; c < 13; c++) { if (this.aScore[c] < 0) { unused.push(c); } }
    const has = (c: number): boolean => unused.indexOf(c) >= 0;
    // 1) 追大顺 / 小顺
    if (has(10) && this.hasStraight(d, 4)) { return this.bestRunDice(d, 4); }
    if (has(9) && this.hasStraight(d, 3)) { return this.bestRunDice(d, 3); }
    // 2) 追快艇/四条/三条/上区：保留出现最多的点数
    const mode: number = this.modeFace(d);
    const mc: number = this.count(d, mode);
    if (mc >= 2 || has(mode - 1)) {
      const keep: boolean[] = [];
      for (let i = 0; i < 5; i++) { keep.push(d[i] === mode); }
      return keep;
    }
    return [false, false, false, false, false];
  }

  // ── 困难档：精确期望值（EV）保留决策 ──

  /** 当前骰面下、未用类别里的最高分 */
  private bestScoreNow(d: number[], unused: number[]): number {
    let best: number = 0;
    for (let i = 0; i < unused.length; i++) {
      const sc: number = this.scoreFor(unused[i], d);
      if (sc > best) { best = sc; }
    }
    return best;
  }

  /** 当前骰面下、未用类别里最高分的类别 */
  private argmaxCat(d: number[], unused: number[]): number {
    let bestCat: number = unused[0];
    let bestSc: number = -1;
    for (let i = 0; i < unused.length; i++) {
      const sc: number = this.scoreFor(unused[i], d);
      if (sc > bestSc) { bestSc = sc; bestCat = unused[i]; }
    }
    return bestCat;
  }

  /** 保留 mask（第 i 位=保留第 i 颗）后、重掷其余骰子一次能得到的最高分期望 */
  private evOfMask(d: number[], mask: number, unused: number[]): number {
    const idx: number[] = [];
    for (let i = 0; i < 5; i++) { if ((mask & (1 << i)) === 0) { idx.push(i); } }
    const k: number = idx.length;
    let total: number = 0;
    let outcomes: number = 1;
    for (let j = 0; j < k; j++) { outcomes *= 6; }
    const nd: number[] = d.slice();
    for (let o = 0; o < outcomes; o++) {
      let x: number = o;
      for (let j = 0; j < k; j++) {
        nd[idx[j]] = 1 + (x % 6);
        x = Math.floor(x / 6);
      }
      total += this.bestScoreNow(nd, unused);
    }
    return total / outcomes;
  }

  /** 困难档第二掷：遍历 32 种保留子集（合计 7^5=16807 个结果），取期望最高者 */
  private hardKeep(d: number[], unused: number[]): boolean[] {
    let bestMask: number = 31;
    let bestEv: number = -1;
    for (let mask = 0; mask < 32; mask++) {
      const ev: number = this.evOfMask(d, mask, unused);
      if (ev > bestEv) { bestEv = ev; bestMask = mask; }
    }
    const keep: boolean[] = [];
    for (let i = 0; i < 5; i++) { keep.push((bestMask & (1 << i)) !== 0); }
    return keep;
  }

  private rerollUnkept(d: number[], k: boolean[]): void {
    for (let i = 0; i < 5; i++) { if (!k[i]) { d[i] = 1 + Math.floor(Math.random() * 6); } }
  }

  private allKept(k: boolean[]): boolean {
    for (let i = 0; i < 5; i++) { if (!k[i]) { return false; } }
    return true;
  }

  private aiStep(): void {
    if (this.over || this.turn !== 1) { return; }
    const t0: number = Date.now();
    const diff: number = GameDiff.of('yahtzee');
    const unused: number[] = [];
    for (let c = 0; c < 13; c++) { if (this.aScore[c] < 0) { unused.push(c); } }
    const d: number[] = [];
    for (let i = 0; i < 5; i++) { d.push(1 + Math.floor(Math.random() * 6)); }
    let rolls: number = 1;
    let bestCat: number = -1;
    let bestSc: number = -1;
    if (diff === 0) {
      // 简单：不保留、全部重掷两次，再从未用格里随机挑一格（可打得很糟）
      for (let r = 0; r < 2; r++) {
        for (let i = 0; i < 5; i++) { d[i] = 1 + Math.floor(Math.random() * 6); }
        rolls++;
      }
      const pick: number = (this.filledCount(this.aScore) * 7 + 3) % unused.length;
      bestCat = unused[pick];
      bestSc = this.scoreFor(bestCat, d);
    } else if (diff === 1) {
      // 普通：顺子/众数启发式保留，三次掷骰后取最高分格
      while (rolls < 3) {
        const k: boolean[] = this.aiKeep(d);
        if (this.allKept(k)) { break; }
        this.rerollUnkept(d, k);
        rolls++;
      }
      bestCat = this.argmaxCat(d, unused);
      bestSc = this.scoreFor(bestCat, d);
    } else {
      // 困难：第一掷启发式保留 → 第二掷精确 EV 选保留子集 → 最后一掷取最高分格
      let k: boolean[] = this.aiKeep(d);
      if (!this.allKept(k) && rolls < 3) { this.rerollUnkept(d, k); rolls++; }
      if (rolls < 3) {
        k = this.hardKeep(d, unused);
        if (!this.allKept(k)) { this.rerollUnkept(d, k); rolls++; }
      }
      bestCat = this.argmaxCat(d, unused);
      bestSc = this.scoreFor(bestCat, d);
    }
    this.dice = d.slice();
    this.aiDice = d.slice();
    const ns: number[] = this.aScore.slice();
    ns[bestCat] = bestSc;
    this.aScore = ns;
    console.info('YAI diff=' + String(diff) + ' rolls=' + String(rolls) + ' dice=' + d.join(',')
      + ' cat=' + String(bestCat) + ' score=' + String(bestSc) + ' ms=' + String(Date.now() - t0));
    this.msg = TG('电脑选了') + ' ' + this.catName(bestCat) + ' +' + String(bestSc);
    Haptics.tap();
    this.tickN++;
    this.afterScore(1);
  }

  private finish(): void {
    if (this.over) { return; }
    this.over = true;
    this.cancelAi();
    this.turn = -1;
    const pt: number = this.total(this.pScore);
    const at: number = this.total(this.aScore);
    const solved: boolean = pt > at;
    this.msg = pt > at ? TG('你赢了！')
      : (pt === at ? TG('和棋') : (LanMatch.isActive() ? TG('对手赢了') : TG('电脑赢了！')));
    this.tickN++;
    if (this.testing) { return; }
    console.info('YEND solved=' + String(solved) + ' p=' + String(pt) + ' a=' + String(at)
      + ' pUpper=' + String(this.upperSum(this.pScore)) + ' aUpper=' + String(this.upperSum(this.aScore)));
    const res: GameResult = {
      gameId: 'yahtzee', solved: solved, score: pt, durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  private hint(): void {
    if (!this.isMyTurn()) { return; }
    if (this.rollsLeft === 3) { this.msg = TG('先点「掷骰」再问提示'); this.tickN++; return; }
    if (this.rollsLeft === 0) {
      let bestCat: number = -1;
      let bestSc: number = -1;
      for (let c = 0; c < 13; c++) {
        if (this.pScore[c] >= 0) { continue; }
        const sc: number = this.scoreFor(c, this.dice);
        if (sc > bestSc) { bestSc = sc; bestCat = c; }
      }
      this.msg = TG('建议：') + this.catName(bestCat) + ' +' + String(bestSc);
      this.tickN++;
      return;
    }
    // 还有掷骰次数：看有没有高分格可拿；否则建议保留出现最多的点数
    let bestCat: number = -1;
    let bestSc: number = -1;
    for (let c = 0; c < 13; c++) {
      if (this.pScore[c] >= 0) { continue; }
      const sc: number = this.scoreFor(c, this.dice);
      if (sc > bestSc) { bestSc = sc; bestCat = c; }
    }
    if (bestSc >= 25) {
      this.msg = TG('建议：') + this.catName(bestCat) + ' +' + String(bestSc) + TG('，也可以保留想追的点数再掷');
    } else {
      this.msg = TG('建议：保留出现最多的点数再掷');
    }
    this.tickN++;
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    if (LanMatch.isActive()) { return; }
    this.testing = true;
    const d1: number[] = [1, 1, 1, 2, 2];
    const t1: boolean = this.scoreFor(0, d1) === 3 && this.scoreFor(1, d1) === 4 && this.scoreFor(2, d1) === 0
      && this.scoreFor(6, d1) === 7 && this.scoreFor(7, d1) === 0 && this.scoreFor(8, d1) === 25
      && this.scoreFor(12, d1) === 7 && this.scoreFor(9, d1) === 0 && this.scoreFor(11, d1) === 0;

    const d2: number[] = [1, 2, 3, 4, 5];
    const t2: boolean = this.scoreFor(9, d2) === 30 && this.scoreFor(10, d2) === 40 && this.scoreFor(6, d2) === 0
      && this.scoreFor(12, d2) === 15 && this.scoreFor(8, d2) === 0;

    const d3: number[] = [2, 3, 4, 5, 6];
    const t3: boolean = this.scoreFor(9, d3) === 30 && this.scoreFor(10, d3) === 40 && this.scoreFor(0, d3) === 0
      && this.scoreFor(5, d3) === 6;

    const d4: number[] = [6, 6, 6, 6, 6];
    const t4: boolean = this.scoreFor(11, d4) === 50 && this.scoreFor(10, d4) === 0 && this.scoreFor(9, d4) === 0
      && this.scoreFor(7, d4) === 30 && this.scoreFor(6, d4) === 30 && this.scoreFor(5, d4) === 30
      && this.scoreFor(8, d4) === 0;

    const d5: number[] = [4, 4, 4, 4, 1];
    const t5: boolean = this.scoreFor(7, d5) === 17 && this.scoreFor(6, d5) === 17 && this.scoreFor(8, d5) === 0
      && this.scoreFor(11, d5) === 0;

    const d6: number[] = [6, 5, 4, 3, 1];
    const t6: boolean = this.scoreFor(9, d6) === 30 && this.scoreFor(10, d6) === 0 && this.scoreFor(12, d6) === 19;

    // t7 上区奖励：合计 63 → +35；62 → +0（构造：各点数出现次数 × 点数 = 63/62 容易验证）
    const s7: number[] = [];
    for (let i = 0; i < 13; i++) { s7.push(-1); }
    s7[0] = 3; s7[1] = 4; s7[2] = 6; s7[3] = 12; s7[4] = 15; s7[5] = 24; // 3+4+6+12+15+24=64
    s7[5] = 23; // 合计 63
    s7[12] = 10;
    const t7: boolean = this.upperSum(s7) === 63 && this.total(s7) === 63 + UPPER_BONUS + 10;
    s7[5] = 22; // 合计 62
    const t7b: boolean = this.upperSum(s7) === 62 && this.total(s7) === 62 + 10;

    // t9 已填数统计
    const t9: boolean = this.filledCount(s7) === 7;

    // t10 保留的骰子不重掷：用 rollDice 相同的逻辑（keep 全 true → 结果不变）
    const before: number[] = this.dice.slice();
    this.keep = [true, true, true, true, true];
    this.rollsLeft = 2;
    this.rollDice();
    let same: boolean = true;
    for (let i = 0; i < 5; i++) { if (this.dice[i] !== before[i]) { same = false; } }
    const t10: boolean = same && this.rollsLeft === 1;

    // t11 随机掷骰落在 1..6
    this.keep = [false, false, false, false, false];
    this.rollsLeft = 2;
    this.rollDice();
    let rangeOk: boolean = true;
    for (let i = 0; i < 5; i++) { if (this.dice[i] < 1 || this.dice[i] > 6) { rangeOk = false; } }
    const t11: boolean = rangeOk && this.rollsLeft === 1 && this.dice.length === 5;

    // t14 困难档收尾取最高分格：五个 6 ⇒ 快艇 50（cat 11）
    // （RC398 真机 t14=false：旧夹具写成四个 6 + 1，那是四条不是快艇，最高分 25 —— 夹具错，已改）
    const un14: number[] = [];
    for (let c = 0; c < 13; c++) { un14.push(c); }
    const d14: number[] = [6, 6, 6, 6, 6];
    const t14: boolean = this.argmaxCat(d14, un14) === 11 && this.bestScoreNow(d14, un14) === 50;

    // t15 困难档 EV 保留：已有大顺 1-5 ⇒ 最优保留是「全留」（EV≥40）
    const d15: number[] = [1, 2, 3, 4, 5];
    const k15: boolean[] = this.hardKeep(d15, un14);
    let ev15: number = -1;
    for (let mask = 0; mask < 32; mask++) {
      const ev: number = this.evOfMask(d15, mask, un14);
      if (ev > ev15) { ev15 = ev; }
    }
    let mask15: number = 0;
    for (let i = 0; i < 5; i++) { if (k15[i]) { mask15 = mask15 | (1 << i); } }
    const t15: boolean = ev15 >= 40 && mask15 === 31 && this.evOfMask(d15, 31, un14) === 40;

    // t16 联机移动编码/复算：s10-41235 ⇒ 大顺 40
    const enc16: string = this.encodeMove(10, [4, 1, 2, 3, 5]);
    const dd16: number[] = [4, 1, 2, 3, 5];
    const t16: boolean = enc16 === 's10-41235' && this.scoreFor(10, dd16) === 40;

    // t12 难度路由
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('yahtzee') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('yahtzee') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t12: boolean = hardOk && easyOk;

    // t13 类别名非空 & 13 类
    let namesOk: boolean = CATS.length === 13;
    for (let c = 0; c < 13; c++) { if (this.catName(c).length === 0) { namesOk = false; } }

    this.testing = false;
    this.reset();
    const t8: boolean = this.total(this.pScore) === 0 && this.filledCount(this.pScore) === 0;
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t7b && t8 && t9 && t10 && t11 && t12 && namesOk && t14 && t15 && t16;
    console.info('YAHTZEETEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t7b=' + String(t7b)
      + ' t8=' + String(t8) + ' t9=' + String(t9) + ' t10=' + String(t10) + ' t11=' + String(t11)
      + ' t12=' + String(t12) + ' t13=' + String(namesOk) + ' t14=' + String(t14) + ' t15=' + String(t15) + ' t16=' + String(t16));
  }

  // ───────── 界面 ─────────

  private rowActive(cat: number): boolean {
    return this.isMyTurn() && this.pScore[cat] < 0 && this.rollsLeft < 3;
  }

  private rowColor(cat: number): string {
    return this.rowActive(cat) ? Palette.violet : Skin.surfaceBg(this.theme.surfaceAlt);
  }

  @Builder
  private catRow(cat: number) {
    Row({ space: Space.xs }) {
      Text(this.catName(cat)).fontSize(LanMatch.isActive() ? FontSize.xxs : FontSize.xs)
        .fontColor(this.rowActive(cat) ? '#FFFFFF' : this.theme.ink).width(190).maxLines(1)
      Text(this.pScore[cat] >= 0 ? String(this.pScore[cat]) : (this.rowActive(cat)
        ? '+' + String(this.scoreFor(cat, this.dice)) : '—'))
        .fontSize(LanMatch.isActive() ? FontSize.xxs : FontSize.xs).fontWeight(FontWeight.Bold)
        .fontColor(this.rowActive(cat) ? '#FFFFFF' : Palette.violet).width(68)
        .textAlign(TextAlign.Center)
      Text(this.aScore[cat] >= 0 ? String(this.aScore[cat]) : '—')
        .fontSize(LanMatch.isActive() ? FontSize.xxs : FontSize.xs)
        .fontColor(this.rowActive(cat) ? '#FFFFFF' : this.theme.inkSoft).width(68)
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .height(LanMatch.isActive() ? 18 : 23)
    .padding({ left: Space.sm, right: Space.sm })
    .borderRadius(Radius.sm)
    .backgroundColor(this.rowColor(cat))
    .onClick(() => { this.chooseCat(cat); })
  }

  build() {
    Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('快艇骰子')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('你') + ' ' + String(this.total(this.pScore)) + ' : ' + String(this.total(this.aScore))
          + ' ' + (LanMatch.isActive() ? TG('对手') : TG('电脑')))
          .fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis }).width('100%')

      Row({ space: Space.xs }) {
        ForEach(DICE_IDX, (i: number) => {
          Text(String(this.dice[i]))
            .fontSize(FontSize.xl).fontWeight(FontWeight.Bold)
            .fontColor(this.isMyTurn() && this.keep[i] ? '#FFFFFF' : this.theme.ink)
            .textAlign(TextAlign.Center)
            .width(48).height(48)
            .borderRadius(Radius.md)
            .backgroundColor(this.isMyTurn() && this.keep[i] ? Palette.violet : Skin.surfaceBg(this.theme.surfaceAlt))
            .onClick(() => { this.toggleKeep(i); })
        }, (i: number) => 'd' + String(i))
        Button(TG('掷骰')).fontSize(FontSize.sm)
          .backgroundColor(Palette.violet).fontColor('#FFFFFF').height(40)
          .enabled(this.isMyTurn() && this.rollsLeft > 0)
          .onClick(() => { Haptics.tap(); this.rollDice(); })
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Button(TG('提示')).fontSize(FontSize.xs)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(32).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('重开')).fontSize(FontSize.xs)
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(32).layoutWeight(1)
          .onClick(() => { Haptics.tap(); if (LanMatch.isActive()) { LanMatch.requestRestart(); } this.reset(); })
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Text(TG('类别')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(this.theme.inkSoft).width(190)
        Text(TG('你')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold).fontColor(Palette.violet).width(68).textAlign(TextAlign.Center)
        Text(LanMatch.isActive() ? TG('对手') : TG('电脑')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.inkSoft).width(68).textAlign(TextAlign.Center)
      }
      .width('100%').padding({ left: Space.sm, right: Space.sm })
      .visibility(LanMatch.isActive() ? Visibility.None : Visibility.Visible)

      ForEach(CATS, (c: number) => {
        this.catRow(c)
      }, (c: number) => 'c' + String(c))
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
