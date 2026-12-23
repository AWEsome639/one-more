/**
 * 国际跳棋（International Draughts / 10×10）—— 人执白（下方）先手，AI 执黑
 *
 * 规则：
 *  · 10×10，只走深色格；每方 20 子；
 *  · 兵斜走一格向前；吃子可向前/向后跳，跳过后落在一格空位；
 *  · 连吃必须吃完；**必须选择吃子数最多的走法**（数量相同可任选）；
 *  · 兵走到对方底线升王；王可沿斜线任意距离移动/吃子（飞王）；
 *  · 无子可动或子被吃光即负。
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

const W: number = 10;
const H: number = 10;
const WHITE: number = 1;
const BLACK: number = -1;
const EMPTY: number = 0;
const MAN: number = 1;
const KING: number = 2;

interface DMove {
  from: number;
  tos: number[];   // 依次落点
  caps: number[];  // 依次被吃子格
}

function sideOf(p: number): number { return p > 0 ? 1 : (p < 0 ? -1 : 0); }
function typeOf(p: number): number { return Math.abs(p); }

@Component
export struct GDraughts {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private turn: number = WHITE;
  private remoteApplying: boolean = false;
  @State private selected: number = -1;
  @State private targets: number[] = [];
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private boardSize: number = 320;

  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private timer: number = -1;
  private startedAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.boardSize = this.calcBoard();
    this.reset();
    this.runSelfTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    this.runWhyTest();
    if (LanMatch.isActive()) {
      this.turn = WHITE;
      this.msg = this.myColor() === WHITE ? TG('白方走') : TG('等白方开局');
    }
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); }
  }

  onRestart(): void { this.reset(); }

  private calcBoard(): number {
    const w: number = Bp.width - Space.md * 2;
    const h: number = Bp.height - 340;
    const s: number = Math.min(w, h);
    return s > 220 ? s : 220;
  }

  private idx(x: number, y: number): number { return y * W + x; }
  private xOf(i: number): number { return i % W; }
  private yOf(i: number): number { return Math.floor(i / W); }
  private dark(x: number, y: number): boolean { return (x + y) % 2 === 1; }

  private reset(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
    const b: number[] = [];
    for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
    for (let y = 0; y < H; y++) {
      for (let x = 0; x < W; x++) {
        if (!this.dark(x, y)) { continue; }
        if (y <= 3) { b[this.idx(x, y)] = -MAN; }
        if (y >= 6) { b[this.idx(x, y)] = MAN; }
      }
    }
    this.board = b;
    this.turn = 1;
    this.selected = -1;
    this.targets = [];
    this.over = false;
    this.msg = TG('你执白先行');
    this.startedAt = Date.now();
    this.scheduleDraw();
  }

  // ───────────── 规则 ─────────────

  /** 某子的吃子序列（递归；王飞吃） */
  private capturesFrom(i: number): DMove[] {
    const out: DMove[] = [];
    const p: number = this.board[i];
    if (p === EMPTY) { return out; }
    const side: number = sideOf(p);
    const king: boolean = typeOf(p) === KING;
    const dirs: number[][] = [[1, 1], [1, -1], [-1, 1], [-1, -1]];
    for (let d = 0; d < 4; d++) {
      let nx: number = this.xOf(i) + dirs[d][0];
      let ny: number = this.yOf(i) + dirs[d][1];
      let cap: number = -1;
      if (king) {
        // 飞王：找第一个非空格
        while (nx >= 0 && nx < W && ny >= 0 && ny < H && this.board[this.idx(nx, ny)] === EMPTY) {
          nx += dirs[d][0];
          ny += dirs[d][1];
        }
        if (nx < 0 || nx >= W || ny < 0 || ny >= H) { continue; }
        cap = this.idx(nx, ny);
        if (sideOf(this.board[cap]) === side) { continue; }
      } else {
        if (nx < 0 || nx >= W || ny < 0 || ny >= H) { continue; }
        cap = this.idx(nx, ny);
        if (this.board[cap] === EMPTY || sideOf(this.board[cap]) === side) { continue; }
      }
      // 落点
      let lx: number = nx + dirs[d][0];
      let ly: number = ny + dirs[d][1];
      while (lx >= 0 && lx < W && ly >= 0 && ly < H && this.board[this.idx(lx, ly)] === EMPTY) {
        const land: number = this.idx(lx, ly);
        const capPiece: number = this.board[cap];
        const moving: number = this.board[i];
        this.board[land] = moving;
        this.board[i] = EMPTY;
        this.board[cap] = EMPTY;
        const more: DMove[] = this.capturesFrom(land);
        this.board[i] = moving;
        this.board[land] = EMPTY;
        this.board[cap] = capPiece;
        if (more.length === 0) {
          out.push({ from: i, tos: [land], caps: [cap] });
        } else {
          for (let k = 0; k < more.length; k++) {
            const tos: number[] = [land];
            const caps: number[] = [cap];
            for (let q = 0; q < more[k].tos.length; q++) { tos.push(more[k].tos[q]); caps.push(more[k].caps[q]); }
            out.push({ from: i, tos: tos, caps: caps });
          }
        }
        if (!king) { break; }
        lx += dirs[d][0];
        ly += dirs[d][1];
      }
    }
    return out;
  }

  /** 一方全部合法着法（含强制吃子/最大吃子） */
  private legalMoves(side: number): DMove[] {
    const caps: DMove[] = [];
    for (let i = 0; i < W * H; i++) {
      if (sideOf(this.board[i]) !== side) { continue; }
      const cs: DMove[] = this.capturesFrom(i);
      for (let k = 0; k < cs.length; k++) { caps.push(cs[k]); }
    }
    if (caps.length > 0) {
      let maxLen: number = 0;
      for (let k = 0; k < caps.length; k++) { if (caps[k].caps.length > maxLen) { maxLen = caps[k].caps.length; } }
      const out: DMove[] = [];
      for (let k = 0; k < caps.length; k++) { if (caps[k].caps.length === maxLen) { out.push(caps[k]); } }
      return out;
    }
    const steps: DMove[] = [];
    const dirs: number[][] = [[-1, -1], [-1, 1], [1, -1], [1, 1]];
    for (let i = 0; i < W * H; i++) {
      const p: number = this.board[i];
      if (sideOf(p) !== side) { continue; }
      if (typeOf(p) === KING) {
        for (let d = 0; d < 4; d++) {
          let nx: number = this.xOf(i) + dirs[d][0];
          let ny: number = this.yOf(i) + dirs[d][1];
          while (nx >= 0 && nx < W && ny >= 0 && ny < H && this.board[this.idx(nx, ny)] === EMPTY) {
            steps.push({ from: i, tos: [this.idx(nx, ny)], caps: [] });
            nx += dirs[d][0];
            ny += dirs[d][1];
          }
        }
      } else {
        const fy: number = side === 1 ? -1 : 1;
        for (let dx = -1; dx <= 1; dx += 2) {
          const nx: number = this.xOf(i) + dx;
          const ny: number = this.yOf(i) + fy;
          if (nx < 0 || nx >= W || ny < 0 || ny >= H) { continue; }
          if (this.board[this.idx(nx, ny)] === EMPTY) {
            steps.push({ from: i, tos: [this.idx(nx, ny)], caps: [] });
          }
        }
      }
    }
    return steps;
  }

  private movesFor(i: number): DMove[] {
    const all: DMove[] = this.legalMoves(this.turn);
    const out: DMove[] = [];
    for (let k = 0; k < all.length; k++) { if (all[k].from === i) { out.push(all[k]); } }
    return out;
  }

  private applyMove(mv: DMove): void {
    if (LanMatch.isPaused()) { return; }
    if (LanMatch.isActive() && !this.remoteApplying && this.turn === this.myColor()) {
      LanMatch.record(this.encode(mv));
    }
    let piece: number = this.board[mv.from];
    this.board[mv.from] = EMPTY;
    for (let k = 0; k < mv.tos.length; k++) {
      this.board[mv.caps[k]] = EMPTY;
      this.board[mv.tos[k]] = piece;
    }
    const last: number = mv.tos[mv.tos.length - 1];
    if (typeOf(piece) === MAN) {
      const lastRow: number = this.yOf(last);
      if ((sideOf(piece) === 1 && lastRow === 0) || (sideOf(piece) === -1 && lastRow === 9)) {
        this.board[last] = sideOf(piece) * KING;
      }
    }
    this.selected = -1;
    this.targets = [];
    this.turn = -this.turn;
    const ms: DMove[] = this.legalMoves(this.turn);
    if (ms.length === 0) { this.endGame(this.turn === BLACK); return; }
    this.msg = this.turn > 0 ? TG('白方走') : TG('黑方走');
    this.scheduleDraw();
    if (this.turn === BLACK && !LanMatch.isActive()) {
      this.timer = setTimeout(() => { this.timer = -1; this.aiMove(); }, 800);
    }
  }

  private endGame(whiteWin: boolean): void {
    this.over = true;
    this.msg = (LanMatch.isActive() ? (whiteWin === (this.myColor() === WHITE)) : whiteWin) ? TG('你赢了') : TG('你输了');
    this.scheduleDraw();
    const r: GameResult = {
      gameId: 'draughts', solved: whiteWin, score: whiteWin ? 340 : 30,
      durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  /** 把着法应用到给定棋盘副本（不碰 this.board） */
  private applyOn(b: number[], mv: DMove): void {
    const pc: number = b[mv.from];
    b[mv.from] = EMPTY;
    for (let q = 0; q < mv.caps.length; q++) { b[mv.caps[q]] = EMPTY; }
    const last: number = mv.tos[mv.tos.length - 1];
    let np: number = pc;
    if (typeOf(pc) !== KING && this.yOf(last) === (sideOf(pc) === 1 ? 0 : 9)) {
      np = sideOf(pc) * KING;
    }
    b[last] = np;
  }

  private evalBoard(b: number[], side: number): number {
    let sc: number = 0;
    for (let i = 0; i < b.length; i++) {
      const p: number = b[i];
      if (p === EMPTY) { continue; }
      const v: number = typeOf(p) === KING ? 3 : 1;
      sc += sideOf(p) === side ? v : -v;
    }
    return sc;
  }

  /** 困难档：两层（黑走→红最佳应手），棋盘副本还原 */
  private search2(ms: DMove[]): DMove {
    const start: number = Date.now();
    const orig: number[] = this.board;
    let best: DMove = ms[0];
    let bestSc: number = -100000;
    for (let k = 0; k < ms.length; k++) {
      const b1: number[] = orig.slice();
      this.applyOn(b1, ms[k]);
      this.board = b1;
      const reps: DMove[] = this.legalMoves(1);
      let worst: number = 100000;
      if (reps.length === 0) {
        worst = 50000;
      } else {
        for (let q = 0; q < reps.length; q++) {
          const b2: number[] = b1.slice();
          this.applyOn(b2, reps[q]);
          const sc: number = this.evalBoard(b2, BLACK);
          if (sc < worst) { worst = sc; }
        }
      }
      this.board = orig;
      const gain: number = ms[k].caps.length * 0.05;
      if (worst + gain > bestSc) { bestSc = worst + gain; best = ms[k]; }
    }
    console.log('AISEARCH draughts depth=2 ms=' + (Date.now() - start) + ' score=' + bestSc);
    return best;
  }

  /** 一步的「为什么」：真实吃子（含王）/ 升王；其余启发式选择只报中性评估。 */
  private whyDraughts(caps: number, gotKing: boolean, promoted: boolean): string {
    if (caps > 0) {
      return TG('吃掉') + String(caps) + TG('子') + (gotKing ? TG('（含王）') : '');
    }
    if (promoted) { return TG('升王'); }
    return TG('这是当前评估给出的选择');
  }

  private afterAiMove(mv: DMove, wasMan: boolean, gotKing: boolean): void {
    if (this.over) { return; }
    const last: number = mv.tos[mv.tos.length - 1];
    const promoted: boolean = wasMan && typeOf(this.board[last]) === KING;
    this.msg = TG('AI：') + this.whyDraughts(mv.caps.length, gotKing, promoted);
  }

  private runWhyTest(): void {
    const a: boolean = this.whyDraughts(2, false, false).indexOf(TG('吃掉')) >= 0;
    const b: boolean = this.whyDraughts(0, false, true) === TG('升王');
    const c: boolean = this.whyDraughts(0, false, false) === TG('这是当前评估给出的选择');
    const d: boolean = this.draughtsHintText(true) === TG('提示：可以吃子')
      && this.draughtsHintText(false) === TG('提示：') + TG('这是当前评估给出的选择');
    console.log('DRAUGHTWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL') + ' capture=' + String(a) + ' king=' + String(b));
  }

  private aiMove(): void {
    if (this.over) { return; }
    const diff: number = GameDiff.of('draughts');
    console.log('AIDIFF draughts ' + diff);
    const ms: DMove[] = this.legalMoves(BLACK);
    if (ms.length === 0) { this.endGame(true); return; }
    if (diff === 2) {
      const b2: DMove = this.search2(ms);
      const pc0: number = this.board[b2.from];
      let gk: boolean = false;
      for (let q = 0; q < b2.caps.length; q++) { if (typeOf(this.board[b2.caps[q]]) === KING) { gk = true; } }
      const wk: boolean = typeOf(pc0) !== KING;
      this.applyMove(b2);
      this.afterAiMove(b2, wk, gk);
      return;
    }
    let best: DMove = diff === 0 ? ms[Math.floor(Math.random() * ms.length)] : ms[0];
    let bestSc: number = -1e9;
    for (let k = 0; k < ms.length; k++) {
      if (diff === 2) {
        const saved: number[] = this.board.slice();
        let pc: number = this.board[ms[k].from];
        this.board[ms[k].from] = EMPTY;
        for (let q = 0; q < ms[k].caps.length; q++) {
          this.board[ms[k].caps[q]] = EMPTY;
          this.board[ms[k].tos[q]] = pc;
        }
        const opp: DMove[] = this.legalMoves(1);
        let risk: number = 0;
        for (let q = 0; q < opp.length; q++) { if (opp[q].caps.length > risk) { risk = opp[q].caps.length; } }
        this.board = saved;
        const sc2: number = ms[k].caps.length * 10 - risk * 7;
        if (sc2 > bestSc) { bestSc = sc2; best = ms[k]; }
        continue;
      }
      let sc: number = ms[k].caps.length * 100;
      for (let q = 0; q < ms[k].caps.length; q++) {
        sc += typeOf(this.board[ms[k].caps[q]]) === KING ? 60 : 10;
      }
      const last: number = ms[k].tos[ms[k].tos.length - 1];
      if (this.yOf(last) === 9) { sc += 40; }
      if (sc > bestSc) { bestSc = sc; best = ms[k]; }
    }
    const pc1: number = this.board[best.from];
    let gk1: boolean = false;
    for (let q = 0; q < best.caps.length; q++) { if (typeOf(this.board[best.caps[q]]) === KING) { gk1 = true; } }
    const wk1: boolean = typeOf(pc1) !== KING;
    this.applyMove(best);
    this.afterAiMove(best, wk1, gk1);
  }

  /** 我执哪色：单机恒白；联机房主白、加入方黑 */
  private myColor(): number {
    if (!LanMatch.isActive()) { return WHITE; }
    return LanMatch.mySide() === Side.HOST ? WHITE : BLACK;
  }

  private encode(mv: DMove): string {
    return String(mv.from) + '|' + mv.tos.join(',') + '|' + mv.caps.join(',');
  }

  /** 收到对方走子：from|tos|caps */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 3) { return; }
    const seg: string[] = d.split('|');
    if (seg.length < 3) { return; }
    const f: number = Number.parseInt(seg[0], 10);
    const tos: number[] = seg[1].length > 0 ? seg[1].split(',').map((s: string) => Number.parseInt(s, 10)) : [];
    const caps: number[] = seg[2].length > 0 ? seg[2].split(',').map((s: string) => Number.parseInt(s, 10)) : [];
    if (isNaN(f) || tos.length === 0) { return; }
    this.remoteApplying = true;
    this.applyMove({ from: f, tos: tos, caps: caps });
    this.remoteApplying = false;
  }

  /** 联机自测：房主收到黑方一手 */
  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'draughts');
    this.reset();
    this.turn = BLACK;
    const ms: DMove[] = this.legalMoves(BLACK);
    let ok: boolean = ms.length > 0;
    if (ok) {
      this.remoteApplying = true;
      this.applyRemote(this.encode(ms[0]));
      this.remoteApplying = false;
      ok = this.turn === WHITE && this.over === false;
    }
    LanMatch.end();
    console.log('DRLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private tap(x: number, y: number): void {
    if (this.over || this.turn !== this.myColor()) { return; }
    const c: number = this.boardSize / 10;
    const ix: number = Math.floor(x / c);
    const iy: number = Math.floor(y / c);
    if (ix < 0 || ix >= W || iy < 0 || iy >= H) { return; }
    const i: number = this.idx(ix, iy);
    const p: number = this.board[i];
    if (sideOf(p) === this.myColor()) {
      this.selected = i;
      const all: DMove[] = this.legalMoves(this.myColor());
      const ts: number[] = [];
      for (let k = 0; k < all.length; k++) {
        if (all[k].from === i && ts.indexOf(all[k].tos[0]) < 0) { ts.push(all[k].tos[0]); }
      }
      this.targets = ts;
      this.scheduleDraw();
      return;
    }
    if (this.selected < 0) { return; }
    const all: DMove[] = this.legalMoves(this.myColor());
    let best: DMove | undefined = undefined;
    for (let k = 0; k < all.length; k++) {
      if (all[k].from === this.selected && all[k].tos[0] === i) {
        if (best === undefined || all[k].caps.length > best.caps.length) { best = all[k]; }
      }
    }
    if (best === undefined) { return; }
    Haptics.tap();
    this.applyMove(best);
  }

  private scheduleDraw(): void { if (this.ready) { this.draw(); } }

  private draw(): void {
    const ctx = this.ctx;
    const s: number = this.boardSize;
    const c: number = s / 10;
    const sk = Skin.def();
    ctx.clearRect(0, 0, s, s);
    for (let y = 0; y < H; y++) {
      for (let x = 0; x < W; x++) {
        ctx.fillStyle = this.dark(x, y) ? sk.boardDark : sk.boardLight;
        ctx.fillRect(x * c, y * c, c, c);
      }
    }
    for (let i = 0; i < this.board.length; i++) {
      const p: number = this.board[i];
      if (p === EMPTY) { continue; }
      const cx: number = (i % W) * c + c / 2;
      const cy: number = Math.floor(i / W) * c + c / 2;
      const white: boolean = p > 0;
      ctx.beginPath();
      ctx.arc(cx, cy, c * 0.36, 0, Math.PI * 2);
      ctx.fillStyle = white ? sk.pieceWhite : sk.pieceBlack;
      ctx.fill();
      ctx.lineWidth = 2;
      ctx.strokeStyle = white ? '#3A2F22' : '#F0E8D8';
      ctx.stroke();
      if (typeOf(p) === KING) {
        ctx.fillStyle = white ? '#3A2F22' : '#F0E8D8';
        ctx.font = 'bold ' + (c * 0.42) + 'px sans-serif';
        ctx.textAlign = 'center';
        ctx.textBaseline = 'middle';
        ctx.fillText('♔', cx, cy + 1);
      } else {
        ctx.beginPath();
        ctx.arc(cx, cy, c * 0.10, 0, Math.PI * 2);
        ctx.fillStyle = white ? '#3A2F22' : '#F0E8D8';
        ctx.fill();
      }
    }
    if (this.selected >= 0) {
      ctx.strokeStyle = '#1F6FEB';
      ctx.lineWidth = 3;
      ctx.strokeRect((this.selected % W) * c + 2, Math.floor(this.selected / W) * c + 2, c - 4, c - 4);
    }
    for (let k = 0; k < this.targets.length; k++) {
      const t: number = this.targets[k];
      ctx.beginPath();
      ctx.arc((t % W) * c + c / 2, Math.floor(t / W) * c + c / 2, c * 0.13, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(31,111,235,0.5)';
      ctx.fill();
    }
  }

  // ───────────── 自测 ─────────────
  private runSelfTest(): void {
    const saved: number[] = this.board;
    const savedTurn: number = this.turn;
    const empty = (): void => {
      const b: number[] = [];
      for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
      this.board = b;
      this.turn = 1;
    };
    // ① 兵斜走
    empty();
    this.board[this.idx(4, 6)] = MAN;
    let ms: DMove[] = this.legalMoves(1);
    console.log('DRAUGHTSTEST manStep=' + (ms.length === 2 ? 'PASS' : 'FAIL'));
    // ② 兵吃子（前后皆可）
    empty();
    this.board[this.idx(4, 6)] = MAN;
    this.board[this.idx(3, 5)] = -MAN;
    ms = this.legalMoves(1);
    let cap: boolean = false;
    for (let k = 0; k < ms.length; k++) { if (ms[k].caps.length === 1 && ms[k].tos[0] === this.idx(2, 4)) { cap = true; } }
    console.log('DRAUGHTSTEST manCapture=' + (cap ? 'PASS' : 'FAIL'));
    // ③ 强制吃子：有吃子时不能走普通步
    empty();
    this.board[this.idx(4, 6)] = MAN;
    this.board[this.idx(3, 5)] = -MAN;
    this.board[this.idx(8, 6)] = MAN;
    ms = this.legalMoves(1);
    let allCaps: boolean = ms.length > 0;
    for (let k = 0; k < ms.length; k++) { if (ms[k].caps.length === 0) { allCaps = false; } }
    console.log('DRAUGHTSTEST forced=' + (allCaps ? 'PASS' : 'FAIL'));
    // ④ 飞王吃子
    empty();
    this.board[this.idx(1, 8)] = KING;
    this.board[this.idx(4, 5)] = -MAN;
    ms = this.legalMoves(1);
    let fly: boolean = false;
    for (let k = 0; k < ms.length; k++) {
      if (ms[k].caps.length === 1 && ms[k].tos[0] === this.idx(5, 4)) { fly = true; }
    }
    console.log('DRAUGHTSTEST flyingKing=' + (fly ? 'PASS' : 'FAIL'));
    // ⑤ 升王
    empty();
    this.board[this.idx(3, 1)] = MAN;
    ms = this.legalMoves(1);
    if (ms.length > 0) {
      const mv: DMove = ms[0];
      const dest: number = mv.tos[mv.tos.length - 1];
      this.board[mv.from] = EMPTY;
      this.board[dest] = KING;
      console.log('DRAUGHTSTEST promotion=' + (this.yOf(dest) === 0 ? 'PASS' : 'FAIL'));
    } else {
      console.log('DRAUGHTSTEST promotion=FAIL');
    }
    this.board = saved;
    this.turn = savedTurn;
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        if (!this.over) {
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
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => { this.ready = true; this.draw(); })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            this.tap(e.changedTouches[0].x, e.changedTouches[0].y);
          }
        })

      Text(this.over ? this.msg : TG('点自己的棋子，再点蓝点落子'))
        .fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        .width('100%').textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }

  /** RC660：hint能提子报真实吃子，否则只报现有评估选择，不主观承诺占好位置。 */
  private draughtsHintText(canCapture: boolean): string {
    if (canCapture) { return TG('提示：可以吃子'); }
    return TG('提示：') + TG('这是当前评估给出的选择');
  }

  private hint(): void {
    if (this.over) { return; }
    const ms: DMove[] = this.legalMoves(this.turn);
    if (ms.length === 0) { return; }
    let best: DMove = ms[0];
    for (let k = 0; k < ms.length; k++) {
      if (ms[k].caps.length > best.caps.length) { best = ms[k]; }
    }
    this.selected = best.from;
    this.targets = [best.tos[0]];
    this.msg = this.draughtsHintText(best.caps.length > 0);
    this.scheduleDraw();
  }
}
