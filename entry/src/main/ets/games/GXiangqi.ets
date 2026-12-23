/**
 * 中国象棋（Xiangqi）—— 人执红先手，AI 执黑
 *
 * 规则（写全并逐条实现）：
 *  · 9×10 棋盘，中间楚河汉界；红方在下（y7-9 九宫），黑方在上（y0-2 九宫）；
 *  · 帅/将：九宫内直走一步；将帅不能在同一直线上无子相隔（飞将）；
 *  · 仕/士：九宫内斜走一步；
 *  · 相/象：斜走两步，塞象眼不能走，不能过河；
 *  · 马：日字，蹩马腿不能走；
 *  · 车：直线任意格，遇子停；
 *  · 炮：直线任意格，吃子必须隔且只隔一个炮架；
 *  · 兵/卒：向前一步，过河后可横走一步，不可后退；
 *  · 被将军必须应将；无合法着法（将死或困毙）即负；
 *  · 吃到将/帅立即终局。
 *
 * AI：α-β 搜索（深度 2，吃子优先排序），子力 + 兵过河/中心位置评估。
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { Skin } from '../core/Skin';
import { GameDiff } from '../core/GameDiff';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const MATE_XQ: number = 1000000;

/** 棋子类型 */
const K: number = 1;
const A: number = 2;
const B: number = 3;
const N: number = 4;
const R: number = 5;
const C: number = 6;
const P: number = 7;

const EMPTY: number = 0;
const RED: number = 1;       // 正数
const BLACK: number = -1;    // 负数

const W: number = 9;
const H: number = 10;
const AI_DELAY: number = 900;

/** 红方棋子字 */
const RED_CH: string[] = ['', '帅', '仕', '相', '马', '车', '炮', '兵'];
/** 黑方棋子字 */
const BLACK_CH: string[] = ['', '将', '士', '象', '马', '车', '炮', '卒'];

const VAL: number[] = [0, 10000, 200, 200, 420, 900, 460, 100];

function sideOf(p: number): number {
  return p > 0 ? RED : (p < 0 ? BLACK : 0);
}

function typeOf(p: number): number {
  return p > 0 ? p : -p;
}

@Component
export struct GXiangqi {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private turn: number = RED;
  private remoteApplying: boolean = false;
  @State private selected: number = -1;
  @State private targets: number[] = [];
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private boardSize: number = 320;
  @State private lastFrom: number = -1;
  @State private lastTo: number = -1;

  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private timer: number = -1;
  private startedAt: number = 0;
  private moves: number = 0;
  private nodes: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.boardSize = this.calcBoard();
    this.reset();
    this.runSelfTest();
    this.runWhyTest();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    if (LanMatch.isActive()) {
      this.turn = RED;
      this.msg = this.myColor() === RED ? TG('红方走') : TG('等红方开局');
    }
  }

  aboutToDisappear(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); }
  }

  onRestart(): void {
    this.reset();
  }

  private calcBoard(): number {
    const w: number = Bp.width - Space.md * 2;
    const h: number = Bp.height - 360;
    const byW: number = w;
    const byH: number = h * 9 / 10;
    const s: number = Math.min(byW, byH);
    return s > 200 ? s : 200;
  }

  /** 纯规则自测：不依赖 UI，结果打到 hilog（前缀 XQTEST） */
  private runSelfTest(): void {
    const saved: number[] = this.board;
    const savedTurn: number = this.turn;
    const empty = (): void => {
      const b: number[] = [];
      for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
      this.board = b;
    };
    // ① 飞将：双方将帅同列无子
    empty();
    this.board[this.idx(4, 9)] = K;
    this.board[this.idx(4, 0)] = -K;
    console.log('XQTEST flying=' + (this.inCheck(RED) ? 'PASS' : 'FAIL'));
    // ② 炮无架不能吃
    empty();
    this.board[this.idx(3, 9)] = K;
    this.board[this.idx(5, 0)] = -K;
    this.board[this.idx(4, 2)] = -C;
    this.board[this.idx(4, 7)] = C;
    const noScreen: number[] = this.pseudo(4, 2);
    console.log('XQTEST cannonNoScreen=' + (noScreen.indexOf(this.idx(4, 7)) < 0 ? 'PASS' : 'FAIL'));
    // ③ 炮有架可以吃
    empty();
    this.board[this.idx(3, 9)] = K;
    this.board[this.idx(5, 0)] = -K;
    this.board[this.idx(4, 2)] = -C;
    this.board[this.idx(4, 5)] = P;     // 炮架
    this.board[this.idx(4, 7)] = C;
    const withScreen: number[] = this.pseudo(4, 2);
    console.log('XQTEST cannonScreen=' + (withScreen.indexOf(this.idx(4, 7)) >= 0 ? 'PASS' : 'FAIL'));
    // ④ 马腿被压
    empty();
    this.board[this.idx(3, 9)] = K;
    this.board[this.idx(5, 0)] = -K;
    this.board[this.idx(4, 5)] = N;
    this.board[this.idx(4, 4)] = P;
    const horse: number[] = this.pseudo(4, 5);
    console.log('XQTEST horseLeg=' + (horse.indexOf(this.idx(5, 3)) < 0 && horse.indexOf(this.idx(3, 3)) < 0 ? 'PASS' : 'FAIL'));
    // ⑤ 象眼被塞
    empty();
    this.board[this.idx(3, 9)] = K;
    this.board[this.idx(5, 0)] = -K;
    this.board[this.idx(4, 7)] = B;
    this.board[this.idx(3, 6)] = P;
    const ele: number[] = this.pseudo(4, 7);
    console.log('XQTEST elephantEye=' + (ele.indexOf(this.idx(2, 5)) < 0 ? 'PASS' : 'FAIL'));
    // ⑥ 被将军检测
    empty();
    this.board[this.idx(3, 9)] = K;
    this.board[this.idx(4, 0)] = -K;
    this.board[this.idx(4, 7)] = R;
    console.log('XQTEST check=' + (this.inCheck(BLACK) ? 'PASS' : 'FAIL'));
    this.board = saved;
    this.turn = savedTurn;
  }

  /** 我执哪色：单机恒红；联机房主红、加入方黑 */
  private myColor(): number {
    if (!LanMatch.isActive()) { return RED; }
    return LanMatch.mySide() === Side.HOST ? RED : BLACK;
  }

  /** 收到对方走子：from,to */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 2) { return; }
    const parts: string[] = d.split(',');
    if (parts.length < 2) { return; }
    const f: number = Number.parseInt(parts[0], 10);
    const to: number = Number.parseInt(parts[1], 10);
    if (isNaN(f) || isNaN(to) || f < 0 || f >= W * H || to < 0 || to >= W * H) { return; }
    this.remoteApplying = true;
    this.doMove(f, to);
    this.remoteApplying = false;
  }

  /** 联机自测：房主收到黑方卒 3 路推进 */
  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'xiangqi');
    this.reset();
    this.turn = BLACK;
    this.remoteApplying = true;
    this.applyRemote('27,36');
    this.remoteApplying = false;
    const ok: boolean = this.board[36] === -P && this.turn === RED && this.over === false;
    LanMatch.end();
    console.log('XQLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  private reset(): void {
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
    const b: number[] = [];
    for (let i = 0; i < W * H; i++) { b.push(EMPTY); }
    const back: number[] = [R, N, B, A, K, A, B, N, R];
    for (let x = 0; x < 9; x++) {
      b[0 * W + x] = -back[x];
      b[9 * W + x] = back[x];
    }
    b[2 * W + 1] = -C;
    b[2 * W + 7] = -C;
    b[7 * W + 1] = C;
    b[7 * W + 7] = C;
    const ps: number[] = [0, 2, 4, 6, 8];
    for (let i = 0; i < ps.length; i++) {
      b[3 * W + ps[i]] = -P;
      b[6 * W + ps[i]] = P;
    }
    this.board = b;
    this.turn = RED;
    this.selected = -1;
    this.targets = [];
    this.over = false;
    this.lastFrom = -1;
    this.lastTo = -1;
    this.moves = 0;
    this.msg = TG('你执红先行');
    this.startedAt = Date.now();
    this.scheduleDraw();
  }

  private scheduleDraw(): void {
    if (this.ready) { this.draw(); }
  }

  // ───────────────────── 规则 ─────────────────────

  private idx(x: number, y: number): number {
    return y * W + x;
  }

  private inBoard(x: number, y: number): boolean {
    return x >= 0 && x < W && y >= 0 && y < H;
  }

  private inPalace(x: number, y: number, side: number): boolean {
    if (x < 3 || x > 5) { return false; }
    return side === RED ? (y >= 7 && y <= 9) : (y >= 0 && y <= 2);
  }

  private crossedRiver(y: number, side: number): boolean {
    return side === RED ? y <= 4 : y >= 5;
  }

  /** 伪合法着法（不检查自己被将军） */
  private pseudo(x: number, y: number): number[] {
    const p: number = this.board[this.idx(x, y)];
    if (p === EMPTY) { return []; }
    const side: number = sideOf(p);
    const t: number = typeOf(p);
    const out: number[] = [];
    const add = (nx: number, ny: number): void => {
      if (!this.inBoard(nx, ny)) { return; }
      const q: number = this.board[this.idx(nx, ny)];
      if (q !== EMPTY && sideOf(q) === side) { return; }
      out.push(this.idx(nx, ny));
    };
    if (t === K) {
      const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
      for (let i = 0; i < 4; i++) {
        const nx: number = x + dirs[i][0];
        const ny: number = y + dirs[i][1];
        if (this.inPalace(nx, ny, side)) { add(nx, ny); }
      }
      // 飞将：同列无子相隔，可直接吃对方将/帅
      let ny: number = y + (side === RED ? -1 : 1);
      while (this.inBoard(x, ny)) {
        const q: number = this.board[this.idx(x, ny)];
        if (q !== EMPTY) {
          if (typeOf(q) === K && sideOf(q) !== side) { out.push(this.idx(x, ny)); }
          break;
        }
        ny += (side === RED ? -1 : 1);
      }
    } else if (t === A) {
      const ds: number[][] = [[1, 1], [1, -1], [-1, 1], [-1, -1]];
      for (let i = 0; i < 4; i++) {
        const nx: number = x + ds[i][0];
        const ny: number = y + ds[i][1];
        if (this.inPalace(nx, ny, side)) { add(nx, ny); }
      }
    } else if (t === B) {
      const ds: number[][] = [[2, 2], [2, -2], [-2, 2], [-2, -2]];
      for (let i = 0; i < 4; i++) {
        const nx: number = x + ds[i][0];
        const ny: number = y + ds[i][1];
        if (!this.inBoard(nx, ny)) { continue; }
        if (side === RED && ny < 5) { continue; }
        if (side === BLACK && ny > 4) { continue; }
        const eye: number = this.board[this.idx(x + ds[i][0] / 2, y + ds[i][1] / 2)];
        if (eye !== EMPTY) { continue; }
        add(nx, ny);
      }
    } else if (t === N) {
      const mv: number[][] = [
        [1, 2, 0, 1], [-1, 2, 0, 1], [1, -2, 0, -1], [-1, -2, 0, -1],
        [2, 1, 1, 0], [2, -1, 1, 0], [-2, 1, -1, 0], [-2, -1, -1, 0]
      ];
      for (let i = 0; i < mv.length; i++) {
        const nx: number = x + mv[i][0];
        const ny: number = y + mv[i][1];
        if (!this.inBoard(nx, ny)) { continue; }
        const leg: number = this.board[this.idx(x + mv[i][2], y + mv[i][3])];
        if (leg !== EMPTY) { continue; }
        add(nx, ny);
      }
    } else if (t === R) {
      const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
      for (let i = 0; i < 4; i++) {
        let nx: number = x + dirs[i][0];
        let ny: number = y + dirs[i][1];
        while (this.inBoard(nx, ny)) {
          const q: number = this.board[this.idx(nx, ny)];
          if (q === EMPTY) {
            out.push(this.idx(nx, ny));
          } else {
            if (sideOf(q) !== side) { out.push(this.idx(nx, ny)); }
            break;
          }
          nx += dirs[i][0];
          ny += dirs[i][1];
        }
      }
    } else if (t === C) {
      const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
      for (let i = 0; i < 4; i++) {
        let nx: number = x + dirs[i][0];
        let ny: number = y + dirs[i][1];
        let screen: boolean = false;
        while (this.inBoard(nx, ny)) {
          const q: number = this.board[this.idx(nx, ny)];
          if (!screen) {
            if (q === EMPTY) {
              out.push(this.idx(nx, ny));
            } else {
              screen = true;
            }
          } else {
            if (q !== EMPTY) {
              if (sideOf(q) !== side) { out.push(this.idx(nx, ny)); }
              break;
            }
          }
          nx += dirs[i][0];
          ny += dirs[i][1];
        }
      }
    } else if (t === P) {
      const fy: number = side === RED ? -1 : 1;
      add(x, y + fy);
      if (this.crossedRiver(y, side)) {
        add(x - 1, y);
        add(x + 1, y);
      }
    }
    return out;
  }

  /** 找出某方将/帅位置（索引） */
  private kingPos(side: number): number {
    const target: number = side === RED ? K : -K;
    for (let i = 0; i < this.board.length; i++) {
      if (this.board[i] === target) { return i; }
    }
    return -1;
  }

  /** 该方是否被将军（含飞将） */
  private inCheck(side: number): boolean {
    const kp: number = this.kingPos(side);
    if (kp < 0) { return true; }
    const kx: number = kp % W;
    const ky: number = Math.floor(kp / W);
    // 飞将
    const ek: number = this.kingPos(-side);
    if (ek >= 0 && (ek % W) === kx) {
      const ey: number = Math.floor(ek / W);
      let clear: boolean = true;
      const step: number = ey > ky ? 1 : -1;
      for (let yy = ky + step; yy !== ey; yy += step) {
        if (this.board[this.idx(kx, yy)] !== EMPTY) { clear = false; break; }
      }
      if (clear) { return true; }
    }
    // 敌方任意伪着法能到我方将
    for (let i = 0; i < this.board.length; i++) {
      const p: number = this.board[i];
      if (p === EMPTY || sideOf(p) === side) { continue; }
      const ms: number[] = this.pseudo(i % W, Math.floor(i / W));
      for (let j = 0; j < ms.length; j++) {
        if (ms[j] === kp) { return true; }
      }
    }
    return false;
  }

  /** 合法着法（过滤自杀） */
  private legal(x: number, y: number): number[] {
    const p: number = this.board[this.idx(x, y)];
    if (p === EMPTY) { return []; }
    const side: number = sideOf(p);
    const raw: number[] = this.pseudo(x, y);
    const out: number[] = [];
    const from: number = this.idx(x, y);
    for (let i = 0; i < raw.length; i++) {
      const to: number = raw[i];
      const cap: number = this.board[to];
      this.board[to] = p;
      this.board[from] = EMPTY;
      const bad: boolean = this.inCheck(side);
      this.board[from] = p;
      this.board[to] = cap;
      if (!bad) { out.push(to); }
    }
    return out;
  }

  /** 全盘合法着法 [from,to] */
  private allLegal(side: number): number[][] {
    const out: number[][] = [];
    for (let i = 0; i < this.board.length; i++) {
      const p: number = this.board[i];
      if (p === EMPTY || sideOf(p) !== side) { continue; }
      const ms: number[] = this.legal(i % W, Math.floor(i / W));
      for (let j = 0; j < ms.length; j++) { out.push([i, ms[j]]); }
    }
    return out;
  }

  private xqName(p: number): string {
    const t: number = typeOf(p);
    const arr: string[] = p > 0
      ? ['', TG('帅'), TG('仕'), TG('相'), TG('马'), TG('车'), TG('炮'), TG('兵')]
      : ['', TG('将'), TG('士'), TG('象'), TG('马'), TG('车'), TG('炮'), TG('卒')];
    return (t >= 1 && t <= 7) ? arr[t] : '';
  }

  /** 一步的「为什么」：吃子 / 将军 / 过河；其余启发式选择只报中性评估。 */
  private whyXq(mvFrom: number, mvTo: number, cap: number): string {
    const mover: number = this.board[mvTo];
    if (cap !== EMPTY) {
      const base: string = this.xqName(mover) + TG('吃') + this.xqName(cap);
      return this.inCheck(-sideOf(mover)) ? base + TG('，并将军') : base;
    }
    if (this.inCheck(-sideOf(mover))) { return TG('将军'); }
    if (typeOf(mover) === P) {
      const y: number = Math.floor(mvTo / W);
      if ((sideOf(mover) === RED && y <= 4) || (sideOf(mover) === BLACK && y >= 5)) { return TG('过河'); }
    }
    return TG('这是当前评估给出的选择');
  }

  /** 讲解逻辑自测：吃子 / 过河 两条可复算断言 */
  private runWhyTest(): void {
    const snap: number[] = this.board.slice();
    const from: number = this.idx(4, 4);
    const to: number = this.idx(4, 2);
    this.board[to] = R;
    this.board[from] = EMPTY;
    const a: boolean = this.whyXq(from, to, -P).indexOf(TG('吃')) >= 0;
    this.board[to] = P;
    const b: boolean = this.whyXq(from, to, EMPTY) === TG('过河');
    const c: boolean = this.xiangqiHintText(true) === TG('提示：可以吃子')
      && this.xiangqiHintText(false) === TG('提示：') + TG('这是当前评估给出的选择');
    this.board[to] = EMPTY;
    const y: number = this.idx(4, 5);
    this.board[y] = P;
    const d: boolean = this.whyXq(from, y, EMPTY) === TG('这是当前评估给出的选择');
    this.board = snap;
    console.log('XQWHYTEST self=' + ((a && b && c && d) ? 'PASS' : 'FAIL') + ' capture=' + String(a) + ' river=' + String(b));
  }

  private doMove(from: number, to: number): void {
    if (LanMatch.isPaused()) { return; }
    if (LanMatch.isActive() && !this.remoteApplying && this.turn === this.myColor()) {
      LanMatch.record(String(from) + ',' + String(to));
    }
    const p: number = this.board[from];
    const cap: number = this.board[to];
    this.board[to] = p;
    this.board[from] = EMPTY;
    this.lastFrom = from;
    this.lastTo = to;
    this.moves++;
    if (typeOf(cap) === K) {
      this.endGame(sideOf(p) === RED);
      return;
    }
    this.turn = -this.turn;
    this.selected = -1;
    this.targets = [];
    const side: number = this.turn;
    const enemyHas: number[][] = this.allLegal(-side);
    if (enemyHas.length === 0) {
      this.endGame(sideOf(p) === RED);
      return;
    }
    if (this.inCheck(this.turn)) {
      this.msg = side === BLACK ? TG('将军！红方应将') : TG('将军！黑方应将');
    } else {
      this.msg = side === BLACK ? TG('黑方走') : TG('红方走');
    }
    if (sideOf(p) === BLACK) {
      this.msg = TG('AI：') + this.whyXq(from, to, cap);
    }
    this.scheduleDraw();
    if (this.turn === BLACK && !this.over && !LanMatch.isActive()) {
      this.timer = setTimeout(() => { this.timer = -1; this.aiMove(); }, AI_DELAY);
    }
  }

  private endGame(redWin: boolean): void {
    this.over = true;
    this.msg = redWin ? TG('你赢了') : TG('你输了');
    this.scheduleDraw();
    const r: GameResult = {
      gameId: 'xiangqi',
      solved: LanMatch.isActive() ? (redWin === (this.myColor() === RED)) : redWin,
      score: (LanMatch.isActive() ? (redWin === (this.myColor() === RED)) : redWin) ? 300 : 40,
      durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  // ───────────────────── AI ─────────────────────

  private evaluate(side: number): number {
    let sc: number = 0;
    for (let i = 0; i < this.board.length; i++) {
      const p: number = this.board[i];
      if (p === EMPTY) { continue; }
      const s: number = sideOf(p);
      const t: number = typeOf(p);
      let v: number = VAL[t];
      const y: number = Math.floor(i / W);
      if (t === P) {
        if (s === RED) { v += (6 - y) * 12; } else { v += (y - 3) * 12; }
      }
      if (t === N || t === C) {
        const x: number = i % W;
        if (x >= 2 && x <= 6 && y >= 3 && y <= 6) { v += 12; }
      }
      sc += s === side ? v : -v;
    }
    return sc;
  }

  private search(depth: number, alpha: number, beta: number, side: number): number {
    this.nodes++;
    if (depth <= 0 || this.nodes > 2500) { return this.evaluate(side); }
    const moves: number[][] = this.allLegal(side);
    if (moves.length === 0) { return side === RED ? -90000 : 90000; }
    // 吃子优先
    moves.sort((a: number[], b: number[]): number => {
      const ca: number = this.board[a[1]] === EMPTY ? 0 : VAL[typeOf(this.board[a[1]])];
      const cb: number = this.board[b[1]] === EMPTY ? 0 : VAL[typeOf(this.board[b[1]])];
      return cb - ca;
    });
    let best: number = side === RED ? -100000 : 100000;
    for (let i = 0; i < moves.length; i++) {
      const from: number = moves[i][0];
      const to: number = moves[i][1];
      const p: number = this.board[from];
      const cap: number = this.board[to];
      this.board[to] = p;
      this.board[from] = EMPTY;
      let sc: number = 0;
      if (typeOf(cap) === K) {
        sc = side === RED ? 90000 : -90000;
      } else {
        sc = this.search(depth - 1, alpha, beta, -side);
      }
      this.board[from] = p;
      this.board[to] = cap;
      if (side === RED) {
        if (sc > best) { best = sc; }
        if (best > alpha) { alpha = best; }
      } else {
        if (sc < best) { best = sc; }
        if (best < beta) { beta = best; }
      }
      if (beta <= alpha) { break; }
    }
    return best;
  }

  /** 从合法着法里挑黑方最优（1 层评估 + 吃子加权） */
  /** 困难档：两层（我方走→对方最佳应手），用于象棋 */
  private search2(moves: number[][], side: number): number[] {
    const start: number = Date.now();
    let best: number[] = moves[0];
    let bestSc: number = -MATE_XQ;
    for (let k = 0; k < moves.length; k++) {
      const from: number = moves[k][0];
      const to: number = moves[k][1];
      const p: number = this.board[from];
      const cap: number = this.board[to];
      this.board[to] = p;
      this.board[from] = EMPTY;
      const reps: number[][] = this.allLegal(-side);
      let worst: number = MATE_XQ;
      if (reps.length === 0) {
        worst = this.inCheck(-side) ? MATE_XQ - 10 : 0;
      } else {
        for (let q = 0; q < reps.length; q++) {
          const rf: number = reps[q][0];
          const rt: number = reps[q][1];
          const rp: number = this.board[rf];
          const rc: number = this.board[rt];
          this.board[rt] = rp;
          this.board[rf] = EMPTY;
          const sc: number = this.evaluate(side);
          this.board[rf] = rp;
          this.board[rt] = rc;
          if (sc < worst) { worst = sc; }
        }
      }
      this.board[from] = p;
      this.board[to] = cap;
      if (worst > bestSc) { bestSc = worst; best = moves[k]; }
    }
    console.log('AISEARCH xiangqi depth=2 ms=' + (Date.now() - start) + ' score=' + bestSc);
    return best;
  }

  private chooseAi(moves: number[][], side: number): number[] {
    moves.sort((a: number[], b: number[]): number => {
      const ca: number = this.board[a[1]] === EMPTY ? 0 : VAL[typeOf(this.board[a[1]])];
      const cb: number = this.board[b[1]] === EMPTY ? 0 : VAL[typeOf(this.board[b[1]])];
      return cb - ca;
    });
    let best: number[] = moves[0];
    let bestSc: number = -100000;
    for (let i = 0; i < moves.length; i++) {
      const from: number = moves[i][0];
      const to: number = moves[i][1];
      const p: number = this.board[from];
      const cap: number = this.board[to];
      this.board[to] = p;
      this.board[from] = EMPTY;
      let sc: number = this.evaluate(side);
      if (cap !== EMPTY) { sc += VAL[typeOf(cap)] * 0.8; }
      this.board[from] = p;
      this.board[to] = cap;
      if (sc > bestSc) { bestSc = sc; best = moves[i]; }
    }
    return best;
  }

  // ── AI 自对弈（分片跑，避免主线程卡死）──
  private simPlies: number = 0;
  private simAnomalies: number = 0;
  private simEnded: string = '';
  private simTimer: number = -1;

  private startSelfPlay(): void {
    if (this.simTimer >= 0) { clearTimeout(this.simTimer); this.simTimer = -1; }
    this.reset();
    this.simPlies = 0;
    this.simAnomalies = 0;
    this.simEnded = '';
    this.stepSelfPlay();
  }

  private stepSelfPlay(): void {
    for (let k = 0; k < 4; k++) {
      if (this.simPlies >= 400 || this.simEnded.length > 0) { break; }
      const side: number = this.turn;
      const moves: number[][] = this.allLegal(side);
      if (moves.length === 0) { this.simEnded = 'noMoves'; break; }
      let mv: number[] = moves[Math.floor(Math.random() * moves.length)];
      if (side === BLACK) { mv = this.chooseAi(moves, BLACK); }
      let legal: boolean = false;
      for (let q = 0; q < moves.length; q++) {
        if (moves[q][0] === mv[0] && moves[q][1] === mv[1]) { legal = true; break; }
      }
      if (!legal) { this.simAnomalies++; }
      const cap: number = this.board[mv[1]];
      this.board[mv[1]] = this.board[mv[0]];
      this.board[mv[0]] = EMPTY;
      if (typeOf(cap) === K) { this.simEnded = 'capture'; break; }
      this.turn = -this.turn;
      this.simPlies++;
    }
    if (this.simPlies >= 400) { this.simEnded = 'limit'; }
    if (this.simEnded.length > 0) {
      console.log('XQSIM plies=' + this.simPlies + ' end=' + this.simEnded + ' anomalies=' + this.simAnomalies);
      this.simTimer = -1;
      this.reset();
      return;
    }
    this.simTimer = setTimeout(() => { this.simTimer = -1; this.stepSelfPlay(); }, 160);
  }

  /** RC660：hint能提子报真实吃子，否则只报现有评估选择，不主观承诺占好位置。 */
  private xiangqiHintText(canCapture: boolean): string {
    if (canCapture) { return TG('提示：可以吃子'); }
    return TG('提示：') + TG('这是当前评估给出的选择');
  }

  /** 提示：红方最优一步（吃子加权 + 子力/过河），显示理由 */
  private hint(): void {
    if (this.over) { return; }
    const moves: number[][] = this.allLegal(1);
    if (moves.length === 0) { return; }
    const best: number[] = this.chooseAi(moves, 1);
    const cap: number = this.board[best[1]];
    this.selected = best[0];
    const ts: number[] = [];
    ts.push(best[1]);
    this.targets = ts;
    this.lastFrom = best[0];
    this.lastTo = best[1];
    this.msg = this.xiangqiHintText(cap !== EMPTY);
    this.scheduleDraw();
  }

  private aiMove(): void {
    if (this.over) { return; }
    const side: number = BLACK;
    const moves: number[][] = this.allLegal(side);
    if (moves.length === 0) {
      this.endGame(true);
      return;
    }
    const diff: number = GameDiff.of('xiangqi');
    console.log('AIDIFF xiangqi ' + diff);
    const best: number[] = diff === 0
      ? moves[Math.floor(Math.random() * moves.length)]
      : (diff === 2 ? this.search2(moves, BLACK) : this.chooseAi(moves, BLACK));
    const cap: number = this.board[best[1]];
    this.board[best[1]] = this.board[best[0]];
    this.board[best[0]] = EMPTY;
    this.lastFrom = best[0];
    this.lastTo = best[1];
    this.moves++;
    this.turn = RED;
    this.selected = -1;
    this.targets = [];
    if (this.allLegal(RED).length === 0) {
      this.endGame(false);
      return;
    }
    // RC662：单机AI此路径原先绕过whyXq，最终只显“红方走/请应将”；现在展示由走后棋盘推导的真实/AI中性理由。
    this.msg = TG('AI：') + this.whyXq(best[0], best[1], cap);
    this.scheduleDraw();
  }

  // ───────────────────── 交互 ─────────────────────

  private tap(x: number, y: number): void {
    if (this.over || this.turn !== this.myColor()) { return; }
    const c: number = this.boardSize * Bp.scale() / 9;
    const ix: number = Math.round((x - c * 0.5) / c);
    const iy: number = Math.round((y - c * 0.5) / c);
    if (!this.inBoard(ix, iy)) { return; }
    const i: number = this.idx(ix, iy);
    const p: number = this.board[i];
    if (p !== EMPTY && sideOf(p) === this.myColor()) {
      this.selected = i;
      this.targets = this.legal(ix, iy);
      this.scheduleDraw();
      return;
    }
    if (this.selected >= 0 && this.targets.indexOf(i) >= 0) {
      Haptics.tap();
      this.doMove(this.selected, i);
    }
  }

  private padY(): number {
    return 0;
  }

  // ───────────────────── 绘制 ─────────────────────

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const s: number = this.boardSize;
    const c: number = s / 9;
    const top: number = c * 0.5;
    const bx: number = c * 0.5;
    ctx.clearRect(0, 0, s, s);
    const sk = Skin.def();
    ctx.fillStyle = sk.boardLight;
    ctx.fillRect(0, 0, s, s);
    // 横线 10 条
    ctx.strokeStyle = sk.boardLine;
    ctx.lineWidth = 1.2;
    for (let y = 0; y < H; y++) {
      ctx.beginPath();
      ctx.moveTo(bx, top + y * c);
      ctx.lineTo(bx + 8 * c, top + y * c);
      ctx.stroke();
    }
    // 竖线：两侧通到底，中间断在楚河
    for (let x = 0; x < W; x++) {
      ctx.beginPath();
      if (x === 0 || x === 8) {
        ctx.moveTo(bx + x * c, top);
        ctx.lineTo(bx + x * c, top + 9 * c);
      } else {
        ctx.moveTo(bx + x * c, top);
        ctx.lineTo(bx + x * c, top + 4 * c);
        ctx.moveTo(bx + x * c, top + 5 * c);
        ctx.lineTo(bx + x * c, top + 9 * c);
      }
      ctx.stroke();
    }
    // 九宫斜线
    ctx.beginPath();
    ctx.moveTo(bx + 3 * c, top); ctx.lineTo(bx + 5 * c, top + 2 * c);
    ctx.moveTo(bx + 5 * c, top); ctx.lineTo(bx + 3 * c, top + 2 * c);
    ctx.moveTo(bx + 3 * c, top + 7 * c); ctx.lineTo(bx + 5 * c, top + 9 * c);
    ctx.moveTo(bx + 5 * c, top + 7 * c); ctx.lineTo(bx + 3 * c, top + 9 * c);
    ctx.stroke();
    // 楚河
    ctx.fillStyle = sk.boardLine;
    ctx.font = (c * 0.42) + 'px sans-serif';
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.globalAlpha = 0.55;
    ctx.fillText(TG('楚 河'), bx + 2 * c, top + 4.5 * c);
    ctx.fillText(TG('汉 界'), bx + 6 * c, top + 4.5 * c);
    ctx.globalAlpha = 1;
    // 棋子
    for (let i = 0; i < this.board.length; i++) {
      const p: number = this.board[i];
      if (p === EMPTY) { continue; }
      const x: number = bx + (i % W) * c;
      const y: number = top + Math.floor(i / W) * c;
      const side: number = sideOf(p);
      const col: string = side === RED ? '#C0392B' : '#22252B';
      ctx.beginPath();
      ctx.arc(x, y, c * 0.45, 0, Math.PI * 2);
      ctx.fillStyle = '#FFFDF7';
      ctx.fill();
      ctx.lineWidth = i === this.selected ? 3.5 : 1.8;
      ctx.strokeStyle = i === this.selected ? '#1F6FEB' : col;
      ctx.stroke();
      ctx.fillStyle = col;
      ctx.font = 'bold ' + (c * 0.58) + 'px sans-serif';
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(side === RED ? RED_CH[typeOf(p)] : BLACK_CH[typeOf(p)], x, y);
      if (i === this.lastFrom || i === this.lastTo) {
        ctx.beginPath();
        ctx.arc(x, y, c * 0.48, 0, Math.PI * 2);
        ctx.strokeStyle = '#F2C94C';
        ctx.lineWidth = 2;
        ctx.stroke();
      }
    }
    // 可落点
    for (let k = 0; k < this.targets.length; k++) {
      const i: number = this.targets[k];
      const x: number = bx + (i % W) * c;
      const y: number = top + Math.floor(i / W) * c;
      ctx.beginPath();
      ctx.arc(x, y, c * 0.16, 0, Math.PI * 2);
      ctx.fillStyle = '#1F6FEB';
      ctx.globalAlpha = 0.45;
      ctx.fill();
      ctx.globalAlpha = 1;
    }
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
          .fontSize(FontSize.sm)
          .fontColor(this.theme.ink)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .maxLines(2)
        Text(TG('演示'))
          .fontSize(FontSize.xs)
          .fontColor(this.theme.inkSoft)
          .padding({ left: Space.sm, right: Space.sm, top: Space.xs, bottom: Space.xs })
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.full)
          .onClick(() => { Haptics.tap(); this.startSelfPlay(); })
        if (this.over) {
          Text(TG('再来一局'))
            .fontSize(FontSize.xs)
            .fontColor(Accent.inkOn(Palette.primary))
            .padding({ left: Space.md, right: Space.md, top: Space.xs, bottom: Space.xs })
            .backgroundColor(Palette.primary)
            .borderRadius(Radius.full)
            .onClick(() => { Haptics.tap(); this.reset(); })
        }
      }
      .width('100%')

      Canvas(this.ctx)
        .width(this.boardSize)
        .height(this.boardSize * 10 / 9)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.md)
        .border({ width: 1, color: this.theme.line })
        .onReady(() => {
          this.ready = true;
          this.draw();
        })
        .onTouch((e: TouchEvent) => {
          if (e.type === TouchType.Up && e.changedTouches.length > 0) {
            this.tap(e.changedTouches[0].x, e.changedTouches[0].y);
          }
        })

      Text(this.over ? this.msg : TG('点自己的棋子，再点蓝点落子'))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)
        .width('100%')
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
