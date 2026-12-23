/**
 * 将棋（Shogi）—— 人执红（下）先手，AI 执蓝（上）
 *
 * 规则（完整）：
 *  · 9×9；双方各 20 子：玉1 飛1 角1 金2 銀2 桂2 香2 歩9；
 *  · 歩/香/桂/銀/角/飛可升变（自动成棋，进入或离开升变区时）；
 *  · 吃掉的子变成本方持子（未升变），可随时打入空位；
 *  · 打入限制：二歩（同列已有己方未升变歩）、歩/香不能打到底线、桂不能打到最后两线、
 *    打歩詰め（打入歩后对方立即被将死）非法；
 *  · 被将军必须应将；无合法着法即负（将死/困死）。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { Skin } from '../core/Skin';
import { GameDiff } from '../core/GameDiff';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const W: number = 9;
const H: number = 9;
const RED: number = 1;
const BLACK: number = -1;
const EMPTY: number = 0;

const FU: number = 1;
const KY: number = 2;
const KE: number = 3;
const GI: number = 4;
const KI: number = 5;
const KA: number = 6;
const HI: number = 7;
const OU: number = 8;
const TO: number = 9;
const NKY: number = 10;
const NKE: number = 11;
const NGI: number = 12;
const UMA: number = 13;
const RYU: number = 14;

const MATE_SHOGI: number = 1000000;

const NAMES: string[] = ['', '歩', '香', '桂', '銀', '金', '角', '飛', '玉', 'と', '杏', '圭', '全', '馬', '龍'];

function sideOf(p: number): number { return p > 0 ? 1 : (p < 0 ? -1 : 0); }
function typeOf(p: number): number { return Math.abs(p); }
function baseOf(t: number): number {
  if (t === TO) { return FU; }
  if (t === NKY) { return KY; }
  if (t === NKE) { return KE; }
  if (t === NGI) { return GI; }
  if (t === UMA) { return KA; }
  if (t === RYU) { return HI; }
  return t;
}
function promote(t: number): number {
  if (t === FU) { return TO; }
  if (t === KY) { return NKY; }
  if (t === KE) { return NKE; }
  if (t === GI) { return NGI; }
  if (t === KA) { return UMA; }
  if (t === HI) { return RYU; }
  return 0;
}

@Component
export struct GShogi {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private handRed: number[] = [];
  @State private handBlue: number[] = [];
  @State private turn: number = 1;
  private remoteApplying: boolean = false;
  @State private selected: number = -1;
  @State private targets: number[] = [];
  @State private handPick: number = 0;
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private boardSize: number = 320;

  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private timer: number = -1;
  private startedAt: number = 0;
  private cell: number = 36;
  private top: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.boardSize = this.calcBoard();
    this.cell = this.boardSize / 9;
    this.top = 0;
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) {
      this.turn = 1;
      this.msg = this.myColor() === 1 ? TG('红方走') : TG('等红方开局');
    }
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); }
  }

  onRestart(): void { this.reset(); }

  private calcBoard(): number {
    const w: number = Bp.width - Space.md * 2;
    const h: number = Bp.height - 380;
    return Math.min(w, h);
  }

  private reset(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
    const b: number[] = [];
    for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
    const rear: number[] = [KY, KE, GI, KI, OU, KI, GI, KE, KY];
    for (let x = 0; x < 9; x++) {
      b[x] = -rear[x];
      b[72 + x] = rear[x];
    }
    b[10] = -HI; b[16] = -KA;
    b[70] = HI; b[64] = KA;
    for (let x = 0; x < 9; x++) {
      b[18 + x] = -FU;
      b[54 + x] = FU;
    }
    this.board = b;
    const hr: number[] = [0, 0, 0, 0, 0, 0, 0, 0];
    const hb: number[] = [0, 0, 0, 0, 0, 0, 0, 0];
    this.handRed = hr;
    this.handBlue = hb;
    this.turn = 1;
    this.selected = -1;
    this.targets = [];
    this.handPick = 0;
    this.over = false;
    this.msg = TG('你执红先行');
    this.startedAt = Date.now();
    this.scheduleDraw();
  }

  private idx(x: number, y: number): number { return y * W + x; }
  private xOf(i: number): number { return i % W; }
  private yOf(i: number): number { return Math.floor(i / W); }
  private inBoard(x: number, y: number): boolean { return x >= 0 && x < 9 && y >= 0 && y < 9; }

  private stepDirs(t: number, side: number): number[][] {
    const f: number = side === 1 ? -1 : 1;
    if (t === FU) { return [[0, f]]; }
    if (t === KE) { return [[-1, 2 * f], [1, 2 * f]]; }
    if (t === GI) { return [[-1, f], [0, f], [1, f], [-1, -f], [1, -f]]; }
    if (t === KI || t === TO || t === NKY || t === NKE || t === NGI) {
      return [[-1, f], [0, f], [1, f], [-1, 0], [1, 0], [0, -f]];
    }
    if (t === OU) { return [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]; }
    if (t === UMA) { return [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]]; }
    if (t === RYU) { return [[-1, -1], [1, -1], [-1, 1], [1, 1]]; }
    return [];
  }

  private slideDirs(t: number): number[][] {
    if (t === KY) { return [[0, 1]]; }
    if (t === KA || t === UMA) { return [[-1, -1], [1, -1], [-1, 1], [1, 1]]; }
    if (t === HI || t === RYU) { return [[0, -1], [0, 1], [-1, 0], [1, 0]]; }
    return [];
  }

  private pseudoMoves(i: number): number[] {
    const p: number = this.board[i];
    const out: number[] = [];
    if (p === EMPTY) { return out; }
    const side: number = sideOf(p);
    const t: number = typeOf(p);
    const x: number = this.xOf(i);
    const y: number = this.yOf(i);
    const steps: number[][] = this.stepDirs(t, side);
    for (let k = 0; k < steps.length; k++) {
      const nx: number = x + steps[k][0];
      const ny: number = y + steps[k][1];
      if (!this.inBoard(nx, ny)) { continue; }
      const j: number = this.idx(nx, ny);
      if (this.board[j] !== EMPTY && sideOf(this.board[j]) === side) { continue; }
      out.push(j);
    }
    const f: number = side === 1 ? -1 : 1;
    const slide = (dx: number, dy: number): void => {
      let nx: number = x + dx;
      let ny: number = y + dy;
      while (this.inBoard(nx, ny)) {
        const j: number = this.idx(nx, ny);
        if (this.board[j] === EMPTY) {
          out.push(j);
        } else {
          if (sideOf(this.board[j]) !== side) { out.push(j); }
          break;
        }
        nx += dx;
        ny += dy;
      }
    };
    if (t === KY) { slide(0, f); }
    if (t === KA || t === UMA) { slide(-1, -1); slide(1, -1); slide(-1, 1); slide(1, 1); }
    if (t === HI || t === RYU) { slide(0, -1); slide(0, 1); slide(-1, 0); slide(1, 0); }
    return out;
  }

  private inCheck(side: number): boolean {
    let king: number = -1;
    for (let i = 0; i < W * H; i++) {
      if (this.board[i] === side * OU) { king = i; }
    }
    if (king < 0) { return true; }
    for (let i = 0; i < W * H; i++) {
      const p: number = this.board[i];
      if (p === EMPTY || sideOf(p) === side) { continue; }
      const ms: number[] = this.pseudoMoves(i);
      if (ms.indexOf(king) >= 0) { return true; }
    }
    return false;
  }

  private applyMove(from: number, to: number, promo: boolean): void {
    const p: number = this.board[from];
    const cap: number = this.board[to];
    const side: number = sideOf(p);
    if (cap !== EMPTY) {
      const hand: number[] = side === 1 ? this.handRed : this.handBlue;
      const bt: number = baseOf(typeOf(cap));
      hand[bt] = hand[bt] + 1;
      if (side === 1) { this.handRed = hand; } else { this.handBlue = hand; }
    }
    let np: number = p;
    if (promo) {
      const nt: number = promote(typeOf(p));
      if (nt > 0) { np = side * nt; }
    }
    this.board[to] = np;
    this.board[from] = EMPTY;
  }

  private restore(from: number, to: number, before: number, cap: number, wasPromo: boolean): void {
    this.board[from] = before;
    this.board[to] = cap;
    if (cap !== EMPTY) {
      const side: number = sideOf(before);
      const hand: number[] = side === 1 ? this.handRed : this.handBlue;
      const bt: number = baseOf(typeOf(cap));
      hand[bt] = hand[bt] - 1;
      if (side === 1) { this.handRed = hand; } else { this.handBlue = hand; }
    }
  }

  private legalMoves(side: number): number[][] {
    return this.generate(side, true);
  }

  /** 合法着法：走子（可升变则两种）+ 打入 */
  private generate(side: number, drops: boolean): number[][] {
    const out: number[][] = [];
    for (let i = 0; i < W * H; i++) {
      const p: number = this.board[i];
      if (p === EMPTY || sideOf(p) !== side) { continue; }
      const t: number = typeOf(p);
      const canPromo: boolean = promote(t) > 0;
      const zone: boolean = side === 1 ? (this.yOf(i) <= 2) : (this.yOf(i) >= 6);
      const ms: number[] = this.pseudoMoves(i);
      for (let k = 0; k < ms.length; k++) {
        const to: number = ms[k];
        const toZone: boolean = side === 1 ? (this.yOf(to) <= 2) : (this.yOf(to) >= 6);
        const promoOpts: boolean[] = [false];
        if (canPromo && (zone || toZone)) { promoOpts.push(true); }
        for (let q = 0; q < promoOpts.length; q++) {
          const before: number = p;
          const cap: number = this.board[to];
          this.applyMove(i, to, promoOpts[q]);
          const bad: boolean = this.inCheck(side);
          this.restore(i, to, before, cap, promoOpts[q]);
          if (!bad) {
            const mv: number[] = [i, to, promoOpts[q] ? 1 : 0];
            out.push(mv);
          }
        }
      }
    }
    if (!drops) { return out; }
    const hand: number[] = side === 1 ? this.handRed : this.handBlue;
    for (let bt = 1; bt <= 7; bt++) {
      if (hand[bt] <= 0) { continue; }
      for (let to = 0; to < W * H; to++) {
        if (this.board[to] !== EMPTY) { continue; }
        const y: number = this.yOf(to);
        if (bt === FU || bt === KY) {
          if (side === 1 ? y === 0 : y === 8) { continue; }
        }
        if (bt === KE) {
          if (side === 1 ? y <= 1 : y >= 7) { continue; }
        }
        if (bt === FU) {
          let nifu: boolean = false;
          for (let yy = 0; yy < 9; yy++) {
            if (this.board[this.idx(this.xOf(to), yy)] === side * FU) { nifu = true; }
          }
          if (nifu) { continue; }
        }
        // 打入后自己不能处将；打ち歩詰め：歩打入直接闷死对方非法
        this.board[to] = side * bt;
        const bad: boolean = this.inCheck(side);
        let illegal: boolean = bad;
        if (!illegal && bt === FU) {
          const enemy: number = -side;
          if (this.inCheck(enemy) && this.generate(enemy, false).length === 0) {
            illegal = true;
          }
        }
        this.board[to] = EMPTY;
        if (illegal) { continue; }
        out.push([-(bt), to, 0]);
      }
    }
    return out;
  }

  private endGame(redWin: boolean): void {
    this.over = true;
    this.msg = redWin ? TG('你赢了') : TG('你输了');
    this.scheduleDraw();
    const r: GameResult = {
      gameId: 'shogi', solved: LanMatch.isActive() ? (redWin === (this.myColor() === 1)) : redWin,
      score: (LanMatch.isActive() ? (redWin === (this.myColor() === 1)) : redWin) ? 400 : 40,
      durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  private afterMove(): void {
    this.turn = -this.turn;
    this.selected = -1;
    this.targets = [];
    this.handPick = 0;
    const ms: number[][] = this.legalMoves(this.turn);
    if (ms.length === 0) {
      this.endGame(this.turn === BLACK);
      return;
    }
    this.msg = this.turn === 1 ? TG('红方走') : TG('蓝方走');
    this.scheduleDraw();
    if (this.turn === BLACK && !LanMatch.isActive()) {
      this.timer = setTimeout(() => { this.timer = -1; this.aiMove(); }, 900);
    }
  }

  private myColor(): number {
    if (!LanMatch.isActive()) { return 1; }
    return LanMatch.mySide() === Side.HOST ? 1 : BLACK;
  }

  private myHand(): number[] { return this.myColor() === 1 ? this.handRed : this.handBlue; }

  private setMyHand(h: number[]): void {
    if (this.myColor() === 1) { this.handRed = h; } else { this.handBlue = h; }
  }

  /** 对方动作：m,from,to,promo 或 d,type,to */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 3) { return; }
    const seg: string[] = d.split(',');
    const op: string = seg[0];
    if (op === 'm' && seg.length >= 4) {
      const f: number = Number.parseInt(seg[1], 10);
      const to: number = Number.parseInt(seg[2], 10);
      const pr: number = Number.parseInt(seg[3], 10);
      if (isNaN(f) || isNaN(to)) { return; }
      this.remoteApplying = true;
      this.applyMove(f, to, pr === 1);
      this.afterMove();
      this.remoteApplying = false;
    } else if (op === 'd' && seg.length >= 3) {
      const bt: number = Number.parseInt(seg[1], 10);
      const to: number = Number.parseInt(seg[2], 10);
      if (isNaN(bt) || isNaN(to) || bt <= 0) { return; }
      this.remoteApplying = true;
      const opp: number = -this.myColor();
      const hand: number[] = opp === 1 ? this.handRed : this.handBlue;
      if (hand[bt] > 0) {
        hand[bt] = hand[bt] - 1;
        if (opp === 1) { this.handRed = hand; } else { this.handBlue = hand; }
        this.board[to] = opp * bt;
        this.handPick = 0;
        this.afterMove();
      }
      this.remoteApplying = false;
    }
  }

  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'shogi');
    this.reset();
    this.turn = BLACK;
    const ms: number[][] = this.legalMoves(BLACK);
    let ok: boolean = ms.length > 0;
    if (ok) {
      const mv: number[] = ms[0];
      this.remoteApplying = true;
      this.applyRemote('m,' + String(mv[0]) + ',' + String(mv[1]) + ',' + String(mv[2]));
      this.remoteApplying = false;
      ok = this.board[mv[1]] !== 0 && this.turn === 1 && this.over === false;
    }
    LanMatch.end();
    console.log('SGLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private tap(x: number, y: number): void {
    if (LanMatch.isPaused()) { return; }
    if (this.over || this.turn !== this.myColor()) { return; }
    const c: number = this.boardSize / 9;
    const ix: number = Math.floor(x / c);
    const iy: number = Math.floor(y / c);
    if (!this.inBoard(ix, iy)) { return; }
    const i: number = this.idx(ix, iy);
    if (this.handPick > 0) {
      const mv: number[] = [-(this.handPick), i, 0];
      if (!this.containsMove(this.legalMoves(this.myColor()), mv)) { return; }
      Haptics.tap();
      if (LanMatch.isActive() && !this.remoteApplying) { LanMatch.record('d,' + String(this.handPick) + ',' + String(i)); }
      const hand: number[] = this.myHand();
      hand[this.handPick] = hand[this.handPick] - 1;
      this.setMyHand(hand);
      this.board[i] = this.myColor() * this.handPick;
      this.handPick = 0;
      this.afterMove();
      return;
    }
    const p: number = this.board[i];
    if (sideOf(p) === this.myColor()) {
      this.selected = i;
      const ms: number[][] = this.legalMoves(this.myColor());
      const ts: number[] = [];
      for (let k = 0; k < ms.length; k++) {
        if (ms[k][0] === i) {
          const to: number = ms[k][1];
          if (ts.indexOf(to) < 0) { ts.push(to); }
        }
      }
      this.targets = ts;
      this.scheduleDraw();
      return;
    }
    if (this.selected < 0) { return; }
    const ms: number[][] = this.legalMoves(this.myColor());
    let chosen: number[] | undefined = undefined;
    for (let k = 0; k < ms.length; k++) {
      if (ms[k][0] === this.selected && ms[k][1] === i) { chosen = ms[k]; }
    }
    if (chosen === undefined) { return; }
    Haptics.tap();
    if (LanMatch.isActive() && !this.remoteApplying) {
      LanMatch.record('m,' + String(chosen[0]) + ',' + String(chosen[1]) + ',' + String(chosen[2]));
    }
    this.applyMove(chosen[0], chosen[1], chosen[2] === 1);
    this.afterMove();
  }

  private redCount(bt: number): number {
    const h: number[] = this.handRed;
    return h[bt];
  }

  /** RC660：桌面走子能提子报真实吃子，否则只报现有评估选择；打入另有原句。 */
  private shogiHintText(canCapture: boolean): string {
    if (canCapture) { return TG('提示：可以吃子'); }
    return TG('提示：') + TG('这是当前评估给出的选择');
  }

  /** 提示：给红方找一步（吃子/升变/推进），并高亮 */
  private hint(): void {
    if (this.over || this.turn !== 1) { return; }
    const ms: number[][] = this.legalMoves(1);
    if (ms.length === 0) { return; }
    let best: number[] = ms[0];
    let bestSc: number = -1e9;
    for (let k = 0; k < ms.length; k++) {
      const mv: number[] = ms[k];
      let sc: number = 0;
      if (mv[0] < 0) {
        sc += 2;
      } else {
        const cap: number = this.board[mv[1]];
        if (cap !== EMPTY) { sc += typeOf(cap) * 3; }
        if (mv[2] === 1) { sc += 5; }
        sc -= Math.abs(this.yOf(mv[1]) - 3) * 0.2;
      }
      if (sc > bestSc) { bestSc = sc; best = mv; }
    }
    if (best[0] < 0) {
      // 打入：高亮空位即可，保持手牌选择
      this.handPick = -best[0];
      this.msg = TG('提示：打入这里');
      this.targets = [best[1]];
      this.scheduleDraw();
      return;
    }
    this.selected = best[0];
    this.targets = [best[1]];
    const cap: number = this.board[best[1]];
    this.msg = this.shogiHintText(cap !== EMPTY);
    this.scheduleDraw();
  }

  private containsMove(list: number[][], mv: number[]): boolean {
    for (let k = 0; k < list.length; k++) {
      if (list[k][0] === mv[0] && list[k][1] === mv[1]) { return true; }
    }
    return false;
  }

  /** 棋子价值（含成棋） */
  private valOf(tp: number): number {
    const v: number[] = [0, 1, 2, 3, 4, 5, 8, 9, 1000, 6, 7, 6, 8, 11, 12];
    return tp >= 1 && tp <= 14 ? v[tp] : 0;
  }

  private evalSide(side: number): number {
    let sc: number = 0;
    for (let i = 0; i < W * H; i++) {
      const p: number = this.board[i];
      if (p === EMPTY) { continue; }
      const v: number = this.valOf(typeOf(p));
      sc += sideOf(p) === side ? v : -v;
    }
    const hr: number[] = this.handRed;
    const hb: number[] = this.handBlue;
    let rh: number = 0;
    let bh: number = 0;
    for (let t2 = 1; t2 <= 7; t2++) {
      rh += hr[t2] * this.valOf(t2);
      bh += hb[t2] * this.valOf(t2);
    }
    return sc + (side === RED ? rh - bh : bh - rh);
  }

  /** 困难档：两层（蓝走→红最佳应手），着法/打入都显式还原 */
  private search2(ms: number[][], side: number): number[] {
    const start: number = Date.now();
    let best: number[] = ms[0];
    let bestSc: number = -MATE_SHOGI;
    for (let k = 0; k < ms.length; k++) {
      const mv: number[] = ms[k];
      let before: number = 0;
      let cap: number = 0;
      const isDrop: boolean = mv[0] < 0;
      const bt: number = isDrop ? -mv[0] : 0;
      if (isDrop) {
        const h: number[] = this.handBlue;
        h[bt] = h[bt] - 1;
        this.handBlue = h;
        this.board[mv[1]] = -bt;
      } else {
        before = this.board[mv[0]];
        cap = this.board[mv[1]];
        this.applyMove(mv[0], mv[1], mv[2] === 1);
      }
      const reps: number[][] = this.legalMoves(-side);
      let worst: number = MATE_SHOGI;
      if (reps.length === 0) {
        worst = this.inCheck(-side) ? MATE_SHOGI - 10 : 0;
      } else {
        for (let q = 0; q < reps.length; q++) {
          const rp: number[] = reps[q];
          let rBefore: number = 0;
          let rCap: number = 0;
          const rDrop: boolean = rp[0] < 0;
          const rbt: number = rDrop ? -rp[0] : 0;
          if (rDrop) {
            const h2: number[] = this.handRed;
            h2[rbt] = h2[rbt] - 1;
            this.handRed = h2;
            this.board[rp[1]] = rbt;
          } else {
            rBefore = this.board[rp[0]];
            rCap = this.board[rp[1]];
            this.applyMove(rp[0], rp[1], rp[2] === 1);
          }
          const sc: number = this.evalSide(side);
          if (sc < worst) { worst = sc; }
          if (rDrop) {
            this.board[rp[1]] = EMPTY;
            const h3: number[] = this.handRed;
            h3[rbt] = h3[rbt] + 1;
            this.handRed = h3;
          } else {
            this.restore(rp[0], rp[1], rBefore, rCap, rp[2] === 1);
          }
        }
      }
      if (isDrop) {
        this.board[mv[1]] = EMPTY;
        const h4: number[] = this.handBlue;
        h4[bt] = h4[bt] + 1;
        this.handBlue = h4;
      } else {
        this.restore(mv[0], mv[1], before, cap, mv[2] === 1);
      }
      if (worst > bestSc) { bestSc = worst; best = mv; }
    }
    console.log('AISEARCH shogi depth=2 ms=' + (Date.now() - start) + ' score=' + bestSc);
    return best;
  }

  private aiMove(): void {
    if (this.over) { return; }
    const ms: number[][] = this.legalMoves(-1);
    if (ms.length === 0) { this.endGame(true); return; }
    const diff: number = GameDiff.of('shogi');
    console.log('AIDIFF shogi ' + diff);
    let best: number[] = ms[Math.floor(Math.random() * ms.length)];
    if (diff === 2) {
      best = this.search2(ms, BLACK);
    } else if (diff > 0) {
      let bestSc: number = -1e9;
      for (let k = 0; k < ms.length; k++) {
        const mv: number[] = ms[k];
        let sc: number = 0;
        if (mv[0] < 0) {
          sc += 3;
        } else {
          const cap: number = this.board[mv[1]];
          if (cap !== EMPTY) { sc += typeOf(cap) * 2; }
          if (mv[2] === 1) { sc += 4; }
          sc += (this.yOf(mv[1]) - this.yOf(mv[0])) * 0.5;
          const hand: number[] = this.handBlue;
          if (hand[baseOf(typeOf(this.board[mv[0]]))] >= 0) { sc += 0; }
        }
        if (sc > bestSc) { bestSc = sc; best = mv; }
      }
    }
    const capBefore: number = best[0] >= 0 ? this.board[best[1]] : EMPTY;
    if (best[0] < 0) {
      const bt: number = -best[0];
      const hand: number[] = this.handBlue;
      hand[bt] = hand[bt] - 1;
      this.handBlue = hand;
      this.board[best[1]] = -bt;
    } else {
      this.applyMove(best[0], best[1], best[2] === 1);
    }
    this.afterMove();
    if (!this.over) {
      this.msg = TG('AI：') + this.whyShogi(best, capBefore);
      this.scheduleDraw();
    }
  }

  /** 一步的「为什么」：打入 / 吃子 / 升变 / 将军；其余启发式选择只报中性评估。 */
  private whyShogi(mv: number[], cap: number): string {
    if (mv[0] < 0) { return TG('打入') + NAMES[-mv[0]]; }
    const mover: number = this.board[mv[1]];
    let base: string = '';
    if (cap !== EMPTY) { base = NAMES[typeOf(mover)] + TG('吃') + NAMES[typeOf(cap)]; }
    if (mv[2] === 1) { base = base.length > 0 ? base + TG('、升变') : TG('升变'); }
    if (base.length === 0 && this.inCheck(this.turn)) { base = TG('将军'); }
    return base.length > 0 ? base : TG('这是当前评估给出的选择');
  }

  /** 讲解逻辑自测：吃子 / 打入 */
  private runWhyTest(): void {
    const snap: number[] = this.board.slice();
    this.board[10] = FU;
    this.board[20] = -FU;
    const a: boolean = this.whyShogi([10, 20, 0], -FU).indexOf(TG('吃')) >= 0;
    const b: boolean = this.whyShogi([-FU, 30, 0], EMPTY).indexOf(TG('打入')) >= 0;
    this.board = snap;
    const c: boolean = this.shogiHintText(true) === TG('提示：可以吃子')
      && this.shogiHintText(false) === TG('提示：') + TG('这是当前评估给出的选择');
    const d: boolean = this.whyShogi([10, 30, 0], EMPTY) === TG('这是当前评估给出的选择');
    console.log('SHOGIWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL') + ' capture=' + String(a) + ' drop=' + String(b));
  }

  private scheduleDraw(): void { if (this.ready) { this.draw(); } }

  private draw(): void {
    const ctx = this.ctx;
    const c: number = this.boardSize / 9;
    const sk = Skin.def();
    ctx.clearRect(0, 0, this.boardSize, this.boardSize);
    // 木盘
    ctx.fillStyle = sk.boardLight;
    ctx.fillRect(0, 0, this.boardSize, this.boardSize);
    for (let y = 0; y < 9; y++) {
      for (let x = 0; x < 9; x++) {
        ctx.strokeStyle = sk.boardLine;
        ctx.lineWidth = 1;
        ctx.strokeRect(x * c, y * c, c, c);
      }
    }
    // 持子（上：蓝；下：红）
    ctx.fillStyle = '#3A2A1A';
    ctx.font = (c * 0.34) + 'px sans-serif';
    ctx.textAlign = 'left';
    ctx.textBaseline = 'middle';

    // 棋子
    for (let i = 0; i < W * H; i++) {
      const p: number = this.board[i];
      if (p === EMPTY) { continue; }
      const cx: number = this.xOf(i) * c + c / 2;
      const cy: number = this.yOf(i) * c + c / 2;
      const red: boolean = p > 0;
      ctx.beginPath();
      ctx.moveTo(cx, cy - c * 0.40);
      ctx.lineTo(cx + c * 0.34, cy - c * 0.18);
      ctx.lineTo(cx + c * 0.34, cy + c * 0.34);
      ctx.lineTo(cx - c * 0.34, cy + c * 0.34);
      ctx.lineTo(cx - c * 0.34, cy - c * 0.18);
      ctx.closePath();
      ctx.fillStyle = red ? sk.pieceWhite : sk.pieceBlack;
      ctx.fill();
      ctx.strokeStyle = red ? '#8A5A2B' : sk.boardLight;
      ctx.lineWidth = 1.5;
      ctx.stroke();
      ctx.fillStyle = red ? '#4A2A12' : sk.pieceWhite;
      ctx.font = 'bold ' + (c * 0.52) + 'px serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(NAMES[typeOf(p)], cx, cy + c * 0.04);
    }
    if (this.selected >= 0) {
      ctx.strokeStyle = '#1F6FEB';
      ctx.lineWidth = 3;
      ctx.strokeRect(this.xOf(this.selected) * c + 2, this.yOf(this.selected) * c + 2, c - 4, c - 4);
    }
    for (let k = 0; k < this.targets.length; k++) {
      const t: number = this.targets[k];
      ctx.beginPath();
      ctx.arc(this.xOf(t) * c + c / 2, this.yOf(t) * c + c / 2, c * 0.12, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(31,111,235,0.5)';
      ctx.fill();
    }
  }

  private runSelfTest(): void {
    const saved: number[] = this.board;
    const empty = (): void => {
      const b: number[] = [];
      for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
      this.board = b;
    };
    const has = (ms: number[], to: number): boolean => ms.indexOf(to) >= 0;
    empty();
    this.board[this.idx(4, 4)] = FU;
    console.log('SHOGITEST fu=' + (has(this.pseudoMoves(this.idx(4, 4)), this.idx(4, 3)) ? 'PASS' : 'FAIL'));
    empty();
    this.board[this.idx(4, 4)] = KE;
    console.log('SHOGITEST ke=' + (has(this.pseudoMoves(this.idx(4, 4)), this.idx(3, 2)) ? 'PASS' : 'FAIL'));
    empty();
    this.board[this.idx(4, 4)] = KA;
    console.log('SHOGITEST ka=' + (has(this.pseudoMoves(this.idx(4, 4)), this.idx(0, 0)) ? 'PASS' : 'FAIL'));
    empty();
    this.board[this.idx(4, 4)] = HI;
    console.log('SHOGITEST hi=' + (has(this.pseudoMoves(this.idx(4, 4)), this.idx(4, 0)) ? 'PASS' : 'FAIL'));
    empty();
    this.board[this.idx(4, 4)] = OU;
    console.log('SHOGITEST ou=' + (this.pseudoMoves(this.idx(4, 4)).length === 8 ? 'PASS' : 'FAIL'));
    console.log('SHOGITEST promo=' + (promote(FU) === TO && promote(HI) === RYU ? 'PASS' : 'FAIL'));
    this.board = saved;
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        if (!this.over && this.turn === 1) {
          Text(TG('提示'))
            .fontSize(FontSize.xs)
            .fontColor(Accent.inkOn(Palette.primary))
            .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
            .backgroundColor(Palette.primary)
            .borderRadius(Radius.full)
            .onClick(() => { Haptics.tap(); this.hint(); })
        }
        Text(this.msg)
          .fontSize(FontSize.sm).fontColor(this.theme.ink)
          .fontWeight(FontWeight.Medium).layoutWeight(1).maxLines(2)
        if (this.over) {
          Text(TG('再来一局'))
            .fontSize(FontSize.xs)
            .fontColor(Accent.inkOn(Palette.primary))
            .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
            .backgroundColor(Palette.primary).borderRadius(Radius.full)
            .onClick(() => { Haptics.tap(); this.reset(); })
        }
      }
      .width('100%')

      Canvas(this.ctx)
        .width(this.boardSize).height(this.boardSize)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            this.tap(e.changedTouches[0].x, e.changedTouches[0].y);
          }
        })

      // 红方持子：点一枚 → 再点空位打入
      Flex({ wrap: FlexWrap.Wrap }) {
        ForEach([1, 2, 3, 4, 5, 6, 7], (bt: number) => {
          if (this.redCount(bt) > 0) {
            Text(NAMES[bt] + '×' + this.redCount(bt))
              .fontSize(FontSize.xs)
              .fontColor(this.handPick === bt ? Accent.inkOn(Palette.primary) : this.theme.ink)
              .padding({ left: Space.sm, right: Space.sm, top: 4, bottom: 4 })
              .backgroundColor(this.handPick === bt ? Palette.primary : this.theme.surfaceAlt)
              .borderRadius(Radius.sm)
              .margin({ right: Space.xs, bottom: Space.xs })
              .onClick(() => { Haptics.tap(); this.handPick = this.handPick === bt ? 0 : bt; this.scheduleDraw(); })
          }
        }, (bt: number) => String(bt))
      }
      .width('100%')

      Text(this.over ? this.msg : TG('点自己的棋子，再点蓝点落子'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .width('100%').textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
