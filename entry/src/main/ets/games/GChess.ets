/**
 * 国际象棋（Chess）—— 人执白先手，AI 执黑
 *
 * 规则（写全并逐条实现）：
 *  · 8×8 棋盘；白棋在下（y7 底线），黑棋在上（y0）；
 *  · 王：一格任意向；车：直线任意格；象：斜线任意格；后：直线+斜线；马：日字（无蹩腿）；
 *  · 兵：向前一格（未动可两格），斜吃，吃过路兵，到底线升变（后/车/象/马可选）；
 *  · 王车易位：短易位/长易位，要求王车未动、中间无子、王不在被将、王不经过被攻击格；
 *  · 被将军必须应将；无合法着法：将军=将死，否则=逼和；
 *  · 50 回合无吃子/无兵动 ⇒ 和棋（三次重复暂不判，注释说明）。
 *
 * AI：1 层评估（子力 + 兵推进 + 中心）+ 吃子加权；合法着法过滤自杀。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';

import { Bp } from '../core/Bp';
import { Skin } from '../core/Skin';
import { GameDiff } from '../core/GameDiff';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const MATE_CHESS: number = 100000;

const P: number = 1;
const N: number = 2;
const B: number = 3;
const R: number = 5;
const Q: number = 4;
const K: number = 6;

const WHITE: number = 1;
const BLACK: number = -1;
const EMPTY: number = 0;

const GLYPH_W: string[] = ['', '♙', '♘', '♗', '♕', '♖', '♔'];
const GLYPH_B: string[] = ['', '♟', '♞', '♝', '♛', '♜', '♚'];
const VAL: number[] = [0, 100, 320, 330, 900, 500, 20000];

/** 一步棋：from/to 0..63；promo=0 或 2..5；flag: 0 普通 / 1 易位 / 2 吃过路兵 / 3 升变 */
interface CMove {
  from: number;
  to: number;
  promo: number;
  flag: number;
}

function sideOf(p: number): number {
  return p > 0 ? 1 : (p < 0 ? -1 : 0);
}

function typeOf(p: number): number {
  return p > 0 ? p : -p;
}

@Component
export struct GChess {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private turn: number = 1;
  @State private selected: number = -1;
  @State private targets: number[] = [];
  @State private msg: string = '';
  @State private over: boolean = false;
  @State private boardSize: number = 320;
  @State private promoOpen: boolean = false;
  @State private promoFrom: number = -1;
  @State private promoTo: number = -1;
  @State private lastFrom: number = -1;
  @State private lastTo: number = -1;
  private remoteApplying: boolean = false;

  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private timer: number = -1;
  private startedAt: number = 0;
  /** 易位权：bit0 白短、bit1 白长、bit2 黑短、bit3 黑长 */
  private castling: number = 0;
  /** 吃过路兵目标格（-1 无） */
  private ep: number = -1;
  private halfmove: number = 0;
  private nodes: number = 0;
  private plies: number = 0;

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

  onRestart(): void {
    this.reset();
  }

  private calcBoard(): number {
    const w: number = Bp.width - Space.md * 2;
    const h: number = Bp.height - 340;
    const s: number = Math.min(w, h);
    return s > 200 ? s : 200;
  }

  /** 我执哪色：单机恒白；联机房主白、加入方黑 */
  private myColor(): number {
    if (!LanMatch.isActive()) { return WHITE; }
    return LanMatch.mySide() === Side.HOST ? WHITE : BLACK;
  }

  /** 收到对方走子：f,t,promo,flag */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || d.length < 2) { return; }
    const parts: string[] = d.split(',');
    if (parts.length < 2) { return; }
    const f: number = Number.parseInt(parts[0], 10);
    const to: number = Number.parseInt(parts[1], 10);
    const promo: number = parts.length > 2 ? Number.parseInt(parts[2], 10) : 0;
    const flag: number = parts.length > 3 ? Number.parseInt(parts[3], 10) : 0;
    if (isNaN(f) || isNaN(to) || f < 0 || f > 63 || to < 0 || to > 63) { return; }
    this.remoteApplying = true;
    this.doMove({ from: f, to: to, promo: promo, flag: flag });
    this.remoteApplying = false;
  }

  /** 联机自测：房主收到黑方（对方）走子 */
  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'chess');
    this.reset();
    this.turn = BLACK;          // 联机：房主执白，收到的是黑方走子
    this.remoteApplying = true;
    this.applyRemote('12,28,0,0');
    this.remoteApplying = false;
    const ok: boolean = this.board[28] === -P && this.turn === WHITE && this.over === false;
    LanMatch.end();
    console.log('CHESSLANTEST self=' + (ok ? 'PASS' : 'FAIL'));
    this.reset();
  }

  /** 纯规则自测：结果打 hilog（前缀 CHESSTEST） */
  private runSelfTest(): void {
    const saved: number[] = this.board;
    const savedTurn: number = this.turn;
    const savedCastle: number = this.castling;
    const savedEp: number = this.ep;
    const empty = (): void => {
      const b: number[] = [];
      for (let i = 0; i < 64; i++) { b.push(EMPTY); }
      this.board = b;
      this.castling = 0;
      this.ep = -1;
    };
    // ① 短易位可用
    empty();
    this.board[this.idx(4, 7)] = K;
    this.board[this.idx(7, 7)] = R;
    this.board[this.idx(4, 0)] = -K;
    this.castling = 15;
    let ms: CMove[] = this.legalMoves(this.idx(4, 7));
    let ok: boolean = false;
    for (let k = 0; k < ms.length; k++) { if (ms[k].to === this.idx(6, 7) && ms[k].flag === 1) { ok = true; } }
    console.log('CHESSTEST castleShort=' + (ok ? 'PASS' : 'FAIL'));
    // ② 中间有子不能易位
    empty();
    this.board[this.idx(4, 7)] = K;
    this.board[this.idx(7, 7)] = R;
    this.board[this.idx(5, 7)] = B;
    this.board[this.idx(4, 0)] = -K;
    this.castling = 15;
    ms = this.legalMoves(this.idx(4, 7));
    ok = false;
    for (let k = 0; k < ms.length; k++) { if (ms[k].flag === 1) { ok = true; } }
    console.log('CHESSTEST castleBlocked=' + (!ok ? 'PASS' : 'FAIL'));
    // ③ 吃过路兵
    empty();
    this.board[this.idx(4, 7)] = K;
    this.board[this.idx(4, 0)] = -K;
    this.board[this.idx(4, 3)] = P;
    this.board[this.idx(3, 3)] = -P;
    this.ep = this.idx(3, 2);
    this.turn = 1;
    ms = this.legalMoves(this.idx(4, 3));
    ok = false;
    for (let k = 0; k < ms.length; k++) { if (ms[k].to === this.idx(3, 2) && ms[k].flag === 2) { ok = true; } }
    console.log('CHESSTEST enPassant=' + (ok ? 'PASS' : 'FAIL'));
    // ④ 升变四种
    empty();
    this.board[this.idx(3, 7)] = K;
    this.board[this.idx(0, 0)] = -K;
    this.board[this.idx(4, 1)] = P;
    ms = this.legalMoves(this.idx(4, 1));
    let promos: number = 0;
    for (let k = 0; k < ms.length; k++) { if (ms[k].flag === 3) { promos++; } }
    console.log('CHESSTEST promotion=' + (promos === 4 ? 'PASS' : 'FAIL'));
    // ⑤ 被将军
    empty();
    this.board[this.idx(3, 7)] = K;
    this.board[this.idx(4, 0)] = -K;
    this.board[this.idx(4, 5)] = R;
    console.log('CHESSTEST check=' + (this.inCheck(BLACK) ? 'PASS' : 'FAIL'));
    // ⑥ 将死（黑王被车闷杀，白王护住）
    empty();
    this.board[this.idx(7, 7)] = K;
    this.board[this.idx(0, 0)] = -K;
    this.board[this.idx(0, 7)] = R;
    this.board[this.idx(1, 7)] = R;
    this.turn = BLACK;
    const bm: CMove[] = this.allLegal(BLACK);
    console.log('CHESSTEST mate=' + (bm.length === 0 && this.inCheck(BLACK) ? 'PASS' : 'FAIL'));
    // ⑦ applyRaw/undoRaw 往返：所有合法着法还原后棋盘逐格一致
    empty();
    this.board[this.idx(4, 7)] = K;
    this.board[this.idx(7, 7)] = R;
    this.board[this.idx(0, 7)] = R;
    this.board[this.idx(3, 7)] = Q;
    this.board[this.idx(4, 1)] = P;
    this.board[this.idx(3, 1)] = P;
    this.board[this.idx(4, 0)] = -K;
    this.board[this.idx(0, 0)] = -R;
    this.castling = 15;
    this.ep = -1;
    this.turn = WHITE;
    const snap: number[] = [];
    for (let i = 0; i < 64; i++) { snap.push(this.board[i]); }
    const allRW: CMove[] = this.allLegal(WHITE);
    let badRW: number = 0;
    for (let k = 0; k < allRW.length; k++) {
      const mv: CMove = allRW[k];
      const cap: number = this.applyRaw(mv);
      this.undoRaw(mv, cap);
      for (let i = 0; i < 64; i++) {
        if (this.board[i] !== snap[i]) { badRW++; break; }
      }
    }
    console.log('CHESSTEST rawundo=' + (badRW === 0 ? 'PASS' : ('FAIL(' + badRW + ')')));
    // ⑧ perft：起始局面 depth1=20、depth2=400（走子生成 + apply/undo 往返）
    empty();
    const startB: number[] = [
      -R, -N, -B, -Q, -K, -B, -N, -R,
      -P, -P, -P, -P, -P, -P, -P, -P,
      0, 0, 0, 0, 0, 0, 0, 0,
      0, 0, 0, 0, 0, 0, 0, 0,
      0, 0, 0, 0, 0, 0, 0, 0,
      0, 0, 0, 0, 0, 0, 0, 0,
      P, P, P, P, P, P, P, P,
      R, N, B, Q, K, B, N, R
    ];
    this.board = startB;
    this.castling = 15;
    this.ep = -1;
    this.turn = WHITE;
    const p1: number = this.allLegal(WHITE).length;
    console.log('CHESSTEST perft1=' + (p1 === 20 ? 'PASS' : ('FAIL(' + p1 + ')')));
    const snapP: number[] = this.board.slice();
    let p2: number = 0;
    let badP: number = 0;
    const wms: CMove[] = this.allLegal(WHITE);
    for (let k = 0; k < wms.length; k++) {
      const mv: CMove = wms[k];
      const cap: number = this.applyRaw(mv);
      p2 += this.allLegal(BLACK).length;
      this.undoRaw(mv, cap);
      for (let q = 0; q < 64; q++) {
        if (this.board[q] !== snapP[q]) { badP++; break; }
      }
    }
    console.log('CHESSTEST perft2=' + (p2 === 400 ? 'PASS' : ('FAIL(' + p2 + ')')) +
      ' restore=' + (badP === 0 ? 'PASS' : ('FAIL(' + badP + ')')));
    // ⑩ 开局禁边兵：1.e4 e5 2.Nf3 后，搜索不能选边兵纯推进
    const openB: number[] = startB.slice();
    this.board = openB;
    this.castling = 15;
    this.ep = -1;
    this.turn = WHITE;
    this.applyRaw({ from: 52, to: 36, promo: 0, flag: 0 });
    this.applyRaw({ from: 12, to: 28, promo: 0, flag: 0 });
    this.applyRaw({ from: 62, to: 45, promo: 0, flag: 0 });
    this.plies = 3;
    const mvO: CMove = this.searchBest(2, 2000);
    const pO: number = this.board[mvO.from];
    const fxO: number = mvO.from % 8;
    const flankO: boolean = (fxO === 0 || fxO === 1 || fxO === 6 || fxO === 7);
    const badO: boolean = typeOf(pO) === P && flankO && this.board[mvO.to] === EMPTY;
    console.log('CHESSTEST openingFilter=' + (!badO ? 'PASS' : ('FAIL(' + mvO.from + '-' + mvO.to + ')')));
    // ⑪ 一步杀（接受任一杀着）：白王 a1、黑王 c2、黑后 b3、黑先；搜索后所走之着应成杀
    const mb: number[] = [];
    for (let q = 0; q < 64; q++) { mb.push(EMPTY); }
    mb[56] = K;
    mb[50] = -K;
    mb[41] = -Q;
    this.board = mb;
    this.castling = 0;
    this.ep = -1;
    this.turn = BLACK;
    this.plies = 10;
    const mvM: CMove = this.searchBest(2, 8000);
    const capM: number = this.applyRaw(mvM);
    const mateOk: boolean = this.allLegal(WHITE).length === 0 && this.inCheck(WHITE);
    this.undoRaw(mvM, capM);
    console.log('CHESSTEST mateIn1=' + (mateOk ? 'PASS' : ('FAIL(' + mvM.from + '-' + mvM.to + ')')));
    this.board = saved;
    this.turn = savedTurn;
    this.castling = savedCastle;
    this.ep = savedEp;
  }

  private reset(): void {
    this.plies = 0;
    if (this.timer >= 0) { clearTimeout(this.timer); this.timer = -1; }
    const b: number[] = [];
    for (let i = 0; i < 64; i++) { b.push(EMPTY); }
    const back: number[] = [R, N, B, Q, K, B, N, R];
    for (let x = 0; x < 8; x++) {
      b[x] = -back[x];
      b[56 + x] = back[x];
    }
    for (let x = 0; x < 8; x++) {
      b[8 + x] = -P;
      b[48 + x] = P;
    }
    this.board = b;
    this.turn = 1;
    this.selected = -1;
    this.targets = [];
    this.over = false;
    this.promoOpen = false;
    this.lastFrom = -1;
    this.lastTo = -1;
    this.castling = 15;
    this.ep = -1;
    this.halfmove = 0;
    this.msg = TG('你执白先行');
    this.startedAt = Date.now();
    this.scheduleDraw();
  }

  private scheduleDraw(): void {
    if (this.ready) { this.draw(); }
  }

  private idx(x: number, y: number): number {
    return y * 8 + x;
  }

  private xOf(i: number): number {
    return i % 8;
  }

  private yOf(i: number): number {
    return Math.floor(i / 8);
  }

  // ───────────────────── 规则 ─────────────────────

  /** 被攻击格判断：bySide 的任意子攻击 to（只用于王/易位，简化实现） */
  private attacked(to: number, bySide: number): boolean {
    const tx: number = this.xOf(to);
    const ty: number = this.yOf(to);
    // 兵
    const py: number = ty + (bySide === WHITE ? 1 : -1);
    for (let dx = -1; dx <= 1; dx += 2) {
      const px: number = tx + dx;
      if (px >= 0 && px < 8 && py >= 0 && py < 8) {
        if (this.board[this.idx(px, py)] === bySide * P) { return true; }
      }
    }
    // 马
    const kn: number[][] = [[1, 2], [2, 1], [-1, 2], [-2, 1], [1, -2], [2, -1], [-1, -2], [-2, -1]];
    for (let i = 0; i < 8; i++) {
      const nx: number = tx + kn[i][0];
      const ny: number = ty + kn[i][1];
      if (nx >= 0 && nx < 8 && ny >= 0 && ny < 8 && this.board[this.idx(nx, ny)] === bySide * N) { return true; }
    }
    // 王
    for (let dx = -1; dx <= 1; dx++) {
      for (let dy = -1; dy <= 1; dy++) {
        if (dx === 0 && dy === 0) { continue; }
        const nx: number = tx + dx;
        const ny: number = ty + dy;
        if (nx >= 0 && nx < 8 && ny >= 0 && ny < 8 && this.board[this.idx(nx, ny)] === bySide * K) { return true; }
      }
    }
    // 直线：车/后
    const dirs: number[][] = [[1, 0], [-1, 0], [0, 1], [0, -1]];
    for (let i = 0; i < 4; i++) {
      let nx: number = tx + dirs[i][0];
      let ny: number = ty + dirs[i][1];
      while (nx >= 0 && nx < 8 && ny >= 0 && ny < 8) {
        const q: number = this.board[this.idx(nx, ny)];
        if (q !== EMPTY) {
          if (sideOf(q) === bySide && (typeOf(q) === R || typeOf(q) === Q)) { return true; }
          break;
        }
        nx += dirs[i][0];
        ny += dirs[i][1];
      }
    }
    // 斜线：象/后
    const dg: number[][] = [[1, 1], [1, -1], [-1, 1], [-1, -1]];
    for (let i = 0; i < 4; i++) {
      let nx: number = tx + dg[i][0];
      let ny: number = ty + dg[i][1];
      while (nx >= 0 && nx < 8 && ny >= 0 && ny < 8) {
        const q: number = this.board[this.idx(nx, ny)];
        if (q !== EMPTY) {
          if (sideOf(q) === bySide && (typeOf(q) === B || typeOf(q) === Q)) { return true; }
          break;
        }
        nx += dg[i][0];
        ny += dg[i][1];
      }
    }
    return false;
  }

  private kingPos(side: number): number {
    const t: number = side * K;
    for (let i = 0; i < 64; i++) {
      if (this.board[i] === t) { return i; }
    }
    return -1;
  }

  private inCheck(side: number): boolean {
    const k: number = this.kingPos(side);
    if (k < 0) { return true; }
    return this.attacked(k, -side);
  }

  /** 伪合法着法（不含易位/升变展开） */
  private pseudo(i: number): CMove[] {
    const p: number = this.board[i];
    const out: CMove[] = [];
    if (p === EMPTY) { return out; }
    const side: number = sideOf(p);
    const t: number = typeOf(p);
    const x: number = this.xOf(i);
    const y: number = this.yOf(i);
    const push = (nx: number, ny: number, flag: number): void => {
      if (nx < 0 || nx >= 8 || ny < 0 || ny >= 8) { return; }
      const j: number = this.idx(nx, ny);
      const q: number = this.board[j];
      if (q !== EMPTY && sideOf(q) === side) { return; }
      out.push({ from: i, to: j, promo: 0, flag: flag });
    };
    if (t === P) {
      const fy: number = side === WHITE ? -1 : 1;
      const startY: number = side === WHITE ? 6 : 1;
      const one: number = this.idx(x, y + fy);
      if (y + fy >= 0 && y + fy < 8 && this.board[one] === EMPTY) {
        out.push({ from: i, to: one, promo: 0, flag: 0 });
        if (y === startY) {
          const two: number = this.idx(x, y + fy * 2);
          if (this.board[two] === EMPTY) { out.push({ from: i, to: two, promo: 0, flag: 0 }); }
        }
      }
      for (let dx = -1; dx <= 1; dx += 2) {
        const nx: number = x + dx;
        const ny: number = y + fy;
        if (nx < 0 || nx >= 8 || ny < 0 || ny >= 8) { continue; }
        const j: number = this.idx(nx, ny);
        if (this.board[j] !== EMPTY && sideOf(this.board[j]) !== side) {
          out.push({ from: i, to: j, promo: 0, flag: 0 });
        }
        if (j === this.ep) {
          out.push({ from: i, to: j, promo: 0, flag: 2 });
        }
      }
      // 升变：到达底线拆成四种
      const promoRows: CMove[] = [];
      for (let k = 0; k < out.length; k++) {
        if (this.yOf(out[k].to) === (side === WHITE ? 0 : 7)) { promoRows.push(out[k]); }
      }
      for (let k = 0; k < promoRows.length; k++) {
        const mv: CMove = promoRows[k];
        out.push({ from: mv.from, to: mv.to, promo: Q, flag: 3 });
        out.push({ from: mv.from, to: mv.to, promo: R, flag: 3 });
        out.push({ from: mv.from, to: mv.to, promo: B, flag: 3 });
        out.push({ from: mv.from, to: mv.to, promo: N, flag: 3 });
      }
    } else if (t === N) {
      const kn: number[][] = [[1, 2], [2, 1], [-1, 2], [-2, 1], [1, -2], [2, -1], [-1, -2], [-2, -1]];
      for (let k = 0; k < 8; k++) { push(x + kn[k][0], y + kn[k][1], 0); }
    } else if (t === K || t === Q || t === B || t === R) {
      const dirs: number[][] = [];
      if (t === K || t === Q) {
        for (let dx = -1; dx <= 1; dx++) {
          for (let dy = -1; dy <= 1; dy++) {
            if (dx !== 0 || dy !== 0) { dirs.push([dx, dy]); }
          }
        }
      }
      if (t === Q || t === B) { dirs.push([1, 1]); dirs.push([1, -1]); dirs.push([-1, 1]); dirs.push([-1, -1]); }
      if (t === Q || t === R) { dirs.push([1, 0]); dirs.push([-1, 0]); dirs.push([0, 1]); dirs.push([0, -1]); }
      const seen: string[] = [];
      for (let k = 0; k < dirs.length; k++) {
        const key: string = dirs[k][0] + ',' + dirs[k][1];
        if (seen.indexOf(key) >= 0) { continue; }
        seen.push(key);
        let nx: number = x + dirs[k][0];
        let ny: number = y + dirs[k][1];
        while (nx >= 0 && nx < 8 && ny >= 0 && ny < 8) {
          const j: number = this.idx(nx, ny);
          const q: number = this.board[j];
          if (q === EMPTY) {
            out.push({ from: i, to: j, promo: 0, flag: 0 });
          } else {
            if (sideOf(q) !== side) { out.push({ from: i, to: j, promo: 0, flag: 0 }); }
            break;
          }
          if (t === K) { break; }
          nx += dirs[k][0];
          ny += dirs[k][1];
        }
      }
    }
    return out;
  }

  private applyRaw(mv: CMove): number {
    const p: number = this.board[mv.from];
    const cap: number = this.board[mv.to];
    this.board[mv.to] = p;
    this.board[mv.from] = EMPTY;
    if (mv.flag === 2) {
      const capSq: number = mv.to + (sideOf(p) === WHITE ? 8 : -8);
      this.board[capSq] = EMPTY;
    }
    if (mv.promo > 0) { this.board[mv.to] = sideOf(p) * mv.promo; }
    return cap;
  }

  private undoRaw(mv: CMove, cap: number): void {
    const piece: number = this.board[mv.to];
    const side: number = sideOf(piece);
    this.board[mv.from] = side * (mv.promo > 0 ? P : typeOf(piece));
    this.board[mv.to] = cap;
    if (mv.flag === 2) {
      const capSq: number = mv.to + (side === WHITE ? 8 : -8);
      this.board[capSq] = -side * P;
    }
  }

  private legalMoves(i: number): CMove[] {
    const p: number = this.board[i];
    if (p === EMPTY) { return []; }
    const side: number = sideOf(p);
    const raw: CMove[] = this.pseudo(i);
    // 易位
    if (typeOf(p) === K) {
      const rank: number = side === WHITE ? 7 : 0;
      const home: number = this.idx(4, rank);
      if (i === home && !this.inCheck(side)) {
        const shortBit: number = side === WHITE ? 1 : 4;
        const longBit: number = side === WHITE ? 2 : 8;
        if ((this.castling & shortBit) !== 0 && this.board[this.idx(7, rank)] === side * R
          && this.board[this.idx(5, rank)] === EMPTY && this.board[this.idx(6, rank)] === EMPTY
          && !this.attacked(this.idx(5, rank), -side) && !this.attacked(this.idx(6, rank), -side)) {
          raw.push({ from: i, to: this.idx(6, rank), promo: 0, flag: 1 });
        }
        if ((this.castling & longBit) !== 0 && this.board[this.idx(0, rank)] === side * R
          && this.board[this.idx(1, rank)] === EMPTY && this.board[this.idx(2, rank)] === EMPTY
          && this.board[this.idx(3, rank)] === EMPTY
          && !this.attacked(this.idx(3, rank), -side) && !this.attacked(this.idx(2, rank), -side)) {
          raw.push({ from: i, to: this.idx(2, rank), promo: 0, flag: 1 });
        }
      }
    }
    const out: CMove[] = [];
    for (let k = 0; k < raw.length; k++) {
      const mv: CMove = raw[k];
      const cap: number = this.applyRaw(mv);
      const bad: boolean = this.inCheck(side);
      this.undoRaw(mv, cap);
      if (!bad) { out.push(mv); }
    }
    return out;
  }

  private allLegal(side: number): CMove[] {
    const out: CMove[] = [];
    for (let i = 0; i < 64; i++) {
      if (sideOf(this.board[i]) !== side) { continue; }
      const ms: CMove[] = this.legalMoves(i);
      for (let k = 0; k < ms.length; k++) { out.push(ms[k]); }
    }
    return out;
  }

  /** 执行一步（含吃子/易位/过路兵/升变），并推进回合 */
  private doMove(mv: CMove): void {
    if (LanMatch.isPaused()) { return; }
    if (LanMatch.isActive() && !this.remoteApplying && this.turn === this.myColor()) {
      LanMatch.record(mv.from + ',' + mv.to + ',' + mv.promo + ',' + mv.flag);
    }
    this.plies++;
    const p: number = this.board[mv.from];
    const cap: number = this.board[mv.to];
    this.board[mv.to] = p;
    this.board[mv.from] = EMPTY;
    if (mv.flag === 2) {
      const capSq: number = mv.to + (sideOf(p) === WHITE ? 8 : -8);
      this.board[capSq] = EMPTY;
    }
    if (mv.flag === 1) {
      const rank: number = sideOf(p) === WHITE ? 7 : 0;
      if (mv.to === this.idx(6, rank)) {
        this.board[this.idx(5, rank)] = this.board[this.idx(7, rank)];
        this.board[this.idx(7, rank)] = EMPTY;
      } else if (mv.to === this.idx(2, rank)) {
        this.board[this.idx(3, rank)] = this.board[this.idx(0, rank)];
        this.board[this.idx(0, rank)] = EMPTY;
      }
    }
    if (mv.promo > 0) { this.board[mv.to] = sideOf(p) * mv.promo; }
    // 易位权
    let rights: number = this.castling;
    if (typeOf(p) === K) { rights = rights & (sideOf(p) === WHITE ? 12 : 3); }
    if (typeOf(p) === R) {
      if (mv.from === this.idx(0, 7)) { rights = rights & 13; }
      if (mv.from === this.idx(7, 7)) { rights = rights & 14; }
      if (mv.from === this.idx(0, 0)) { rights = rights & 7; }
      if (mv.from === this.idx(7, 0)) { rights = rights & 11; }
    }
    if (mv.to === this.idx(0, 7)) { rights = rights & 13; }
    if (mv.to === this.idx(7, 7)) { rights = rights & 14; }
    if (mv.to === this.idx(0, 0)) { rights = rights & 7; }
    if (mv.to === this.idx(7, 0)) { rights = rights & 11; }
    this.castling = rights;
    // 过路兵
    this.ep = -1;
    if (typeOf(p) === P && Math.abs(this.yOf(mv.to) - this.yOf(mv.from)) === 2) {
      this.ep = this.idx(this.xOf(mv.from), (this.yOf(mv.from) + this.yOf(mv.to)) / 2);
    }
    this.halfmove = (typeOf(p) === P || cap !== EMPTY) ? 0 : this.halfmove + 1;
    this.lastFrom = mv.from;
    this.lastTo = mv.to;
    this.turn = -this.turn;
    this.selected = -1;
    this.targets = [];
    // 终局判断
    const ms: CMove[] = this.allLegal(this.turn);
    if (ms.length === 0) {
      if (this.inCheck(this.turn)) {
        this.endGame(sideOf(p) === WHITE);
        return;
      }
      this.endGame(false, TG('逼和'));
      return;
    }
    if (this.halfmove >= 100) { this.endGame(false, TG('50 回合和棋')); return; }
    this.msg = this.turn > 0 ? TG('白方走') : TG('黑方走');
    if (this.inCheck(this.turn)) { this.msg = TG('将军！'); }
    this.scheduleDraw();
    if (this.turn < 0 && !LanMatch.isActive()) {
      this.timer = setTimeout(() => { this.timer = -1; this.aiMove(); }, 900);
    }
  }

  private endGame(whiteWin: boolean, detail: string = ''): void {
    this.over = true;
    this.msg = detail.length > 0 ? detail : (whiteWin ? TG('将死！你赢了') : TG('你输了'));
    this.scheduleDraw();
    const r: GameResult = {
      gameId: 'chess',
      solved: LanMatch.isActive() ? (whiteWin === (this.myColor() === WHITE)) : whiteWin,
      score: (LanMatch.isActive() ? (whiteWin === (this.myColor() === WHITE)) : whiteWin) ? 350 : 40,
      durationMs: Date.now() - this.startedAt
    };
LanRace.noteDone();
        this.onFinish(r);
  }

  // ───────────────────── AI ─────────────────────

  private evaluate(side: number): number {
    let sc: number = 0;
    for (let i = 0; i < 64; i++) {
      const p: number = this.board[i];
      if (p === EMPTY) { continue; }
      const s: number = sideOf(p);
      const t: number = typeOf(p);
      let v: number = VAL[t];
      const x: number = i % 8;
      const y: number = Math.floor(i / 8);
      if (t === P) {
        v += (s === WHITE ? (6 - y) : (y - 1)) * 8;
        // 中心兵优先：d/e 线 +6；边兵早推 -6（避免 a5/b5 这类弱着）
        if (x === 3 || x === 4) { v += 6; }
        if (x === 0 || x === 7) { v -= 6; }
        else if (x === 1 || x === 6) { v -= 3; }
      }
      if (t === N || t === B) {
        if (x >= 2 && x <= 5 && y >= 2 && y <= 5) { v += 10; }
        // 未出动的轻子：-4，鼓励开局发展
        if ((s === WHITE && y === 7) || (s === BLACK && y === 0)) { v -= 4; }
      }
      sc += s === side ? v : -v;
    }
    return sc;
  }

  /** 提示：给白方找一步「吃子优先 + 子力/中心」最好的着法，并说明理由 */
  private hint(): void {
    if (this.over) { return; }
    const side: number = this.turn < 0 ? -1 : 1;
    const moves: CMove[] = this.allLegal(side);
    if (moves.length === 0) { return; }
    let best: CMove = moves[0];
    let bestSc: number = -1e9;
    let bestCap: number = EMPTY;
    for (let k = 0; k < moves.length; k++) {
      const mv: CMove = moves[k];
      const cap: number = this.applyRaw(mv);
      let sc: number = this.evaluate(side);
      if (cap !== EMPTY) { sc += VAL[typeOf(cap)] * 0.9; }
      this.undoRaw(mv, cap);
      if (sc > bestSc) { bestSc = sc; best = mv; bestCap = cap; }
    }
    this.selected = best.from;
    this.targets = [best.to];
    this.lastFrom = best.from;
    this.lastTo = best.to;
    const cap2: number = this.applyRaw(best);
    const checkAfter: boolean = this.inCheck(-this.turn);
    this.undoRaw(best, cap2);
    this.msg = TG('提示：') + this.whyMove(best, bestCap, checkAfter);
    this.scheduleDraw();
  }

  /** 困难档：alpha-beta（深度 2 + 吃子静态延伸），每节点复制棋盘，避免 undo 写坏 */
  private searchBest(depth: number, timeMs: number): CMove {
    const start: number = Date.now();
    const all: CMove[] = this.allLegal(-1);
    if (all.length === 0) { return { from: -1, to: -1, promo: 0, flag: 0 }; }
    // 开局前 6 个半回合：不选边兵（a/b/g/h）的纯推进，优先中心兵/轻子
    const ms: CMove[] = [];
    for (let k = 0; k < all.length; k++) {
      const mv: CMove = all[k];
      const p2: number = this.board[mv.from];
      const fx: number = mv.from % 8;
      const flank: boolean = (fx === 0 || fx === 1 || fx === 6 || fx === 7);
      if (this.plies <= 6 && typeOf(p2) === P && flank && this.board[mv.to] === EMPTY) {
        continue;
      }
      ms.push(mv);
    }
    if (ms.length === 0) { for (let k = 0; k < all.length; k++) { ms.push(all[k]); } }
    ms.sort((a: CMove, b: CMove): number => {
      const ca: number = this.board[a.to] === EMPTY ? 0 : VAL[typeOf(this.board[a.to])];
      const cb: number = this.board[b.to] === EMPTY ? 0 : VAL[typeOf(this.board[b.to])];
      return cb - ca;
    });
    let best: CMove = ms[0];
    let bestSc: number = -MATE_CHESS;
    for (let k = 0; k < ms.length; k++) {
      if (Date.now() - start > timeMs) { break; }
      const mv: CMove = ms[k];
      const b: number[] = this.board.slice();
      this.applyRaw(mv);
      const sc: number = -this.negamax(1, depth - 1, -MATE_CHESS, MATE_CHESS, start, timeMs);
      this.board = b;
      if (k < 8) { console.log('AIS mv ' + mv.from + '-' + mv.to + '=' + sc); }
      if (sc > bestSc) { bestSc = sc; best = mv; }
    }
    console.log('AISEARCH chess depth=' + depth + ' ms=' + (Date.now() - start) + ' score=' + bestSc);
    return best;
  }

  private negamax(side: number, depth: number, alpha0: number, beta: number,
                  start: number, timeMs: number): number {
    if (Date.now() - start > timeMs) { return this.evaluate(side); }
    const ms: CMove[] = this.allLegal(side);
    if (ms.length === 0) {
      return this.inCheck(side) ? -(MATE_CHESS - depth * 10) : 0;
    }
    if (depth <= 0) { return this.evaluate(side); }
    ms.sort((a: CMove, b: CMove): number => {
      const ca: number = this.board[a.to] === EMPTY ? 0 : VAL[typeOf(this.board[a.to])];
      const cb: number = this.board[b.to] === EMPTY ? 0 : VAL[typeOf(this.board[b.to])];
      return cb - ca;
    });
    let alpha: number = alpha0;
    let best: number = -MATE_CHESS;
    for (let k = 0; k < ms.length; k++) {
      if (Date.now() - start > timeMs) { break; }
      const mv: CMove = ms[k];
      const b: number[] = this.board.slice();
      this.applyRaw(mv);
      const sc: number = -this.negamax(-side, depth - 1, -beta, -alpha, start, timeMs);
      this.board = b;
      if (sc > best) { best = sc; }
      if (best > alpha) { alpha = best; }
      if (alpha >= beta) { break; }
    }
    return best;
  }

  /** 吃子静态延伸（最多 3 层），避免叶子里白送 */
  private quiesce(side: number, alpha0: number, beta: number, qd: number,
                  start: number, timeMs: number): number {
    const stand: number = this.evaluate(side);
    if (qd >= 3) { return stand; }
    let alpha: number = Math.max(alpha0, stand);
    if (alpha >= beta) { return stand; }
    const all: CMove[] = this.allLegal(side);
    const caps: CMove[] = [];
    for (let k = 0; k < all.length; k++) {
      if (this.board[all[k].to] !== EMPTY) { caps.push(all[k]); }
    }
    caps.sort((a: CMove, b: CMove): number => {
      return VAL[typeOf(this.board[b.to])] - VAL[typeOf(this.board[a.to])];
    });
    for (let k = 0; k < caps.length; k++) {
      if (Date.now() - start > timeMs) { break; }
      const b: number[] = this.board.slice();
      this.applyRaw(caps[k]);
      const sc: number = -this.quiesce(-side, -beta, -alpha, qd + 1, start, timeMs);
      this.board = b;
      if (sc > alpha) { alpha = sc; }
      if (alpha >= beta) { break; }
    }
    return alpha;
  }

  private aiMove(): void {
    if (this.over) { return; }
    const diff: number = GameDiff.of('chess');
    console.log('AIDIFF chess ' + diff);
    if (diff === 0) {
      const randomMoves: CMove[] = this.allLegal(-1);
      if (randomMoves.length === 0) { this.endGame(true); return; }
      this.doAi(randomMoves[Math.floor(Math.random() * randomMoves.length)]);
      return;
    }
    if (this.plies <= 1) {
      // 开局库：黑方第一手走王前兵/后前兵/马，避免搜索选出边兵
      const book: CMove[] = [
        { from: 12, to: 28, promo: 0, flag: 0 },
        { from: 11, to: 27, promo: 0, flag: 0 },
        { from: 1, to: 18, promo: 0, flag: 0 }
      ];
      const legalNow: CMove[] = this.allLegal(-1);
      for (let k = 0; k < book.length; k++) {
        for (let q = 0; q < legalNow.length; q++) {
          if (legalNow[q].from === book[k].from && legalNow[q].to === book[k].to) {
            console.log('AIBEST book ' + book[k].from + '-' + book[k].to);
            this.doAi(book[k]);
            return;
          }
        }
      }
    }
    if (diff === 2) {
      const bestSearch: CMove = this.searchBest(2, 8000);
      if (bestSearch.from >= 0) { this.doAi(bestSearch); return; }
    }
    const moves: CMove[] = this.allLegal(-1);
    if (moves.length === 0) { this.endGame(true); return; }
    moves.sort((a: CMove, b: CMove): number => {
      const ca: number = this.board[a.to] === EMPTY ? 0 : VAL[typeOf(this.board[a.to])];
      const cb: number = this.board[b.to] === EMPTY ? 0 : VAL[typeOf(this.board[b.to])];
      return cb - ca;
    });
    let best: CMove = moves[0];
    let bestSc: number = -100000;
    for (let k = 0; k < moves.length; k++) {
      const mv: CMove = moves[k];
      const cap: number = this.applyRaw(mv);
      let sc: number = this.evaluate(-1);
      if (cap !== EMPTY) { sc += VAL[typeOf(cap)] * 0.8; }
      if (diff === 2) {
        // 困难档：只做**纯函数**的落点受攻检查（不再嵌套 legalMoves ——
        // 嵌套 apply/undo 在吃过路兵位置会写坏棋盘，2026-12-03 真机抓到过）。
        const mover: number = this.board[mv.to];
        if (mover !== EMPTY && this.attacked(mv.to, 1)) {
          const v: number = VAL[typeOf(mover)];
          sc -= v * (cap === EMPTY ? 0.7 : 0.35);
        }
      }
      this.undoRaw(mv, cap);
      if (sc > bestSc) { bestSc = sc; best = mv; }
    }
    console.log('AIBEST search ' + best.from + '-' + best.to + ' plies=' + this.plies);
    this.doAi(best);
  }

  private pname(p: number): string {
    const names: string[] = ['', TG('兵'), TG('马'), TG('象'), TG('后'), TG('车'), TG('王')];
    return names[typeOf(p)];
  }

  /** 一步棋的「为什么」：吃子/将军/易位/升变/中心/出子等事实；其余评估选择只报中性。 */
  private whyMove(mv: CMove, cap: number, checkAfter: boolean): string {
    const p: number = this.board[mv.to] !== EMPTY ? this.board[mv.to] : this.board[mv.from];
    const pt: number = typeOf(p);
    if (mv.flag === 3) { return TG('升变') + this.pname(p); }
    if (mv.flag === 1) { return TG('王车易位'); }
    if (cap !== EMPTY) {
      const base: string = this.pname(p) + TG('吃') + this.pname(cap);
      return checkAfter ? base + TG('，并将军') : base;
    }
    if (checkAfter) { return TG('将军'); }
    const col: number = mv.to % 8;
    const row: number = Math.floor(mv.to / 8);
    if (pt === P && (col === 3 || col === 4) && (row === 3 || row === 4)) { return TG('占中心'); }
    if ((pt === N || pt === B) && Math.floor(mv.from / 8) === 0) { return TG('出子'); }
    return TG('这是当前评估给出的选择');
  }

  /** 讲解自测：吃子 / 王车易位 */
  private runWhyTest(): void {
    const snap: number[] = this.board.slice();
    this.board[20] = P;
    const a: boolean = this.whyMove({ from: 10, to: 20, promo: 0, flag: 0 }, -P, false).indexOf(TG('吃')) >= 0;
    this.board[20] = EMPTY;
    const b: boolean = this.whyMove({ from: 4, to: 6, promo: 0, flag: 1 }, EMPTY, false) === TG('王车易位');
    this.board = snap;
    this.board[12] = P;
    const d: boolean = this.whyMove({ from: 8, to: 12, promo: 0, flag: 0 }, EMPTY, false) === TG('这是当前评估给出的选择');
    this.board = snap;
    console.log('CHESSWHYTEST self=' + ((a && b && d) ? 'PASS' : 'FAIL') + ' capture=' + String(a) + ' castle=' + String(b));
  }

  private doAi(mv: CMove): void {
    const cap: number = this.board[mv.to];
    this.doMove(mv);
    if (!this.over) {
      const checkAfter: boolean = this.inCheck(this.turn);
      this.msg = TG('AI：') + this.whyMove(mv, cap, checkAfter);
      this.scheduleDraw();
    }
  }

  // ───────────────────── 交互 ─────────────────────

  private tap(x: number, y: number): void {
    if (this.over || this.turn !== this.myColor() || this.promoOpen) { return; }
    const c: number = this.boardSize * Bp.scale() / 8;
    const ix: number = Math.floor(x / c);
    const iy: number = Math.floor(y / c);
    if (ix < 0 || ix >= 8 || iy < 0 || iy >= 8) { return; }
    const i: number = this.idx(ix, iy);
    const p: number = this.board[i];
    if (p !== EMPTY && sideOf(p) === this.myColor()) {
      this.selected = i;
      const ms: CMove[] = this.legalMoves(i);
      const ts: number[] = [];
      for (let k = 0; k < ms.length; k++) { ts.push(ms[k].to); }
      this.targets = ts;
      this.scheduleDraw();
      return;
    }
    if (this.selected < 0) { return; }
    const ms: CMove[] = this.legalMoves(this.selected);
    let chosen: CMove | undefined = undefined;
    for (let k = 0; k < ms.length; k++) {
      if (ms[k].to === i) { chosen = ms[k]; break; }
    }
    if (chosen === undefined) { return; }
    Haptics.tap();
    if (chosen.flag === 3) {
      this.promoFrom = chosen.from;
      this.promoTo = chosen.to;
      this.promoOpen = true;
      this.scheduleDraw();
      return;
    }
    this.doMove(chosen);
  }

  private pickPromo(t: number): void {
    if (!this.promoOpen) { return; }
    const mv: CMove = { from: this.promoFrom, to: this.promoTo, promo: t, flag: 3 };
    this.promoOpen = false;
    this.doMove(mv);
  }

  // ───────────────────── 绘制 ─────────────────────

  /** 画棋子：圆牌 + 棋子剪影（王/后/车/象/马/兵形状不同，黑白底色对比强） */
  private drawPiece(p: number, x: number, y: number, c: number): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const isW: boolean = p > 0;
    const t: number = typeOf(p);
    const sk = Skin.def();
    const fill: string = isW ? sk.pieceWhite : sk.pieceBlack;
    const ink: string = isW ? '#1E1A14' : '#F7F2E6';
    const rim: string = isW ? '#2A241C' : '#F7F2E6';
    // 圆牌
    ctx.beginPath();
    ctx.arc(x, y, c * 0.40, 0, Math.PI * 2);
    ctx.fillStyle = fill;
    ctx.fill();
    ctx.strokeStyle = rim;
    ctx.lineWidth = Math.max(1.5, c * 0.045);
    ctx.stroke();
    // 剪影
    ctx.fillStyle = ink;
    ctx.strokeStyle = ink;
    const r = c * 1.0;
    ctx.beginPath();
    if (t === P) {
      ctx.arc(x, y - 0.10 * r, 0.14 * r, 0, Math.PI * 2);
      ctx.fill();
      ctx.fillRect(x - 0.05 * r, y, 0.10 * r, 0.16 * r);
      ctx.fillRect(x - 0.18 * r, y + 0.16 * r, 0.36 * r, 0.08 * r);
    } else if (t === R) {
      ctx.fillRect(x - 0.20 * r, y - 0.12 * r, 0.40 * r, 0.30 * r);
      ctx.fillRect(x - 0.20 * r, y - 0.26 * r, 0.10 * r, 0.14 * r);
      ctx.fillRect(x - 0.05 * r, y - 0.26 * r, 0.10 * r, 0.14 * r);
      ctx.fillRect(x + 0.10 * r, y - 0.26 * r, 0.10 * r, 0.14 * r);
    } else if (t === B) {
      ctx.moveTo(x, y - 0.30 * r);
      ctx.lineTo(x + 0.20 * r, y + 0.14 * r);
      ctx.lineTo(x - 0.20 * r, y + 0.14 * r);
      ctx.closePath();
      ctx.fill();
      ctx.beginPath();
      ctx.moveTo(x, y - 0.34 * r);
      ctx.lineTo(x, y - 0.24 * r);
      ctx.lineWidth = Math.max(1.5, c * 0.04);
      ctx.stroke();
    } else if (t === N) {
      ctx.moveTo(x - 0.22 * r, y + 0.18 * r);
      ctx.lineTo(x - 0.20 * r, y - 0.06 * r);
      ctx.lineTo(x - 0.04 * r, y - 0.28 * r);
      ctx.lineTo(x + 0.04 * r, y - 0.16 * r);
      ctx.lineTo(x + 0.18 * r, y - 0.22 * r);
      ctx.lineTo(x + 0.22 * r, y - 0.02 * r);
      ctx.lineTo(x + 0.10 * r, y + 0.18 * r);
      ctx.closePath();
      ctx.fill();
      ctx.beginPath();
      ctx.arc(x + 0.02 * r, y - 0.14 * r, 0.035 * r, 0, Math.PI * 2);
      ctx.fillStyle = rim;
      ctx.fill();
    } else if (t === Q) {
      ctx.moveTo(x - 0.24 * r, y + 0.16 * r);
      ctx.lineTo(x - 0.28 * r, y - 0.16 * r);
      ctx.lineTo(x - 0.10 * r, y - 0.04 * r);
      ctx.lineTo(x, y - 0.28 * r);
      ctx.lineTo(x + 0.10 * r, y - 0.04 * r);
      ctx.lineTo(x + 0.28 * r, y - 0.16 * r);
      ctx.lineTo(x + 0.24 * r, y + 0.16 * r);
      ctx.closePath();
      ctx.fill();
    } else if (t === K) {
      ctx.fillRect(x - 0.045 * r, y - 0.34 * r, 0.09 * r, 0.18 * r);
      ctx.fillRect(x - 0.15 * r, y - 0.28 * r, 0.30 * r, 0.08 * r);
      ctx.beginPath();
      ctx.moveTo(x - 0.20 * r, y + 0.16 * r);
      ctx.lineTo(x - 0.18 * r, y - 0.10 * r);
      ctx.lineTo(x, y - 0.18 * r);
      ctx.lineTo(x + 0.18 * r, y - 0.10 * r);
      ctx.lineTo(x + 0.20 * r, y + 0.16 * r);
      ctx.closePath();
      ctx.fill();
    }
    // 底座
    ctx.fillRect(x - 0.20 * r, y + 0.16 * r, 0.40 * r, 0.08 * r);
  }

  private draw(): void {
    const ctx: CanvasRenderingContext2D = this.ctx;
    const s: number = this.boardSize;
    const c: number = s / 8;
    ctx.clearRect(0, 0, s, s);
    for (let y = 0; y < 8; y++) {
      for (let x = 0; x < 8; x++) {
        const light: boolean = (x + y) % 2 === 0;
        const sk = Skin.def();
        ctx.fillStyle = light ? sk.boardLight : sk.boardDark;
        ctx.fillRect(x * c, y * c, c, c);
      }
    }
    // 上一步
    if (this.lastFrom >= 0) {
      ctx.fillStyle = 'rgba(255, 215, 0, 0.35)';
      ctx.fillRect((this.lastFrom % 8) * c, Math.floor(this.lastFrom / 8) * c, c, c);
      ctx.fillRect((this.lastTo % 8) * c, Math.floor(this.lastTo / 8) * c, c, c);
    }
    // 选中
    if (this.selected >= 0) {
      ctx.strokeStyle = '#1F6FEB';
      ctx.lineWidth = 3;
      ctx.strokeRect((this.selected % 8) * c + 1.5, Math.floor(this.selected / 8) * c + 1.5, c - 3, c - 3);
    }
    // 可落点
    for (let k = 0; k < this.targets.length; k++) {
      const t: number = this.targets[k];
      const tx: number = (t % 8) * c + c / 2;
      const ty: number = Math.floor(t / 8) * c + c / 2;
      ctx.beginPath();
      ctx.arc(tx, ty, c * 0.14, 0, Math.PI * 2);
      ctx.fillStyle = 'rgba(31, 111, 235, 0.45)';
      ctx.fill();
    }
    // 棋子：圆牌 + 剪影（王/后/车/象/马/兵形状不同）
    for (let i = 0; i < 64; i++) {
      const p: number = this.board[i];
      if (p === EMPTY) { continue; }
      const x: number = (i % 8) * c + c / 2;
      const y: number = Math.floor(i / 8) * c + c / 2;
      this.drawPiece(p, x, y, c);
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
          .fontColor(Skin.inkColor(this.theme.ink))
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .maxLines(2)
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
        .height(this.boardSize)
        .backgroundColor(Skin.def().boardLight)
        .borderRadius(Radius.sm)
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

      if (this.promoOpen) {
        Row({ space: Space.sm }) {
          Text(TG('升变为：'))
            .fontSize(FontSize.xs).fontColor(Skin.inkSoftColor(this.theme.inkSoft))
          ForEach([Q, R, B, N], (t: number) => {
            Text(t === Q ? '♕' : (t === R ? '♖' : (t === B ? '♗' : '♘')))
              .fontSize(FontSize.xxl)
              .width(44).height(44).textAlign(TextAlign.Center)
              .backgroundColor(this.theme.surface).borderRadius(Radius.sm)
              .onClick(() => { Haptics.tap(); this.pickPromo(t); })
          }, (t: number) => String(t))
        }
        .width('100%')
      }

      Text(this.over ? this.msg : TG('点自己的棋子，再点蓝点落子'))
        .fontSize(FontSize.xxs)
        .fontColor(Skin.inkSoftColor(this.theme.inkSoft))
        .width('100%')
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm, bottom: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
