/**
 * 五子夹吃 / Pente（#431，经典抽象策略棋 · 9 路快棋版；BOARD）
 *
 * 规则：9×9 棋盘（列 A–I 自左向右，行 1–9 自上向下）。玩家执黑先手，电脑执白后手；每步在空格落一子，落子后不可移动。
 *   夹吃：落子后，在横/竖/两条斜线的任一方向上，若紧邻新子的对方恰好两颗相邻棋子、且这两颗的另一侧紧邻己方棋子，
 *   则这两颗被夹吃的棋子立即被提走。一步可在多个方向、或在同一直线两侧同时夹吃多对（只结算与刚落新子直接相关的对子，不提连锁）。
 *   胜利：落子并完成夹吃后，①己方有 ≥5 颗棋子在横/竖/斜线连续成行；或 ②累计夹吃满 5 对（10 颗）→ 立即获胜。
 *   和棋：棋盘 81 格下满，仍无人达成五连且双方夹吃对子均 <5 → 和棋。
 * 难度（GameDiff.of('pente')）：简单/提示3（1 层自利评估，只看己方收益）；普通/提示2（2 层搜索）；困难/提示1（4 层 α-β 搜索 + 棋型/夹吃评估）。
 *   AI 只读公开棋盘，无作弊；所有档位对战都立即取胜。普通/困难会挡住对手的立即获胜点；简单档层浅可能漏防（自然变弱，不是故意送子）。
 * 提示：必胜点（五连或夹吃满 5 对）→ 双杀（制造两个下一手必胜点且对手无立即获胜）→ 挡威胁（消除对手下一手获胜点）→ 无解提醒 →
 *   夹吃（无立即威胁时优先夹吃）→ 占点进攻。每次 −1；用尽复用旧文案。
 * 计分：玩家胜 100，和 40，负 20；solved=玩家胜（和棋 solved=false）。
 * 日志：PENTE_START diff hints p a target；PENTE_MOVE who=player move=E5 cap=0 p=0 a=0 moves=1；
 *   PENTE_AI diff move=D4 cap=0 p=0 a=0 moves=2；PENTE_HINT kind=win|fork|block|doomed|capture|attack move=E5 hintsLeft=1；
 *   PENTE_END solved score diff moves pPairs aPairs winner=player|ai|draw hintsUsed。p/a 为玩家/电脑累计夹吃对子数。
 * 自测：PENTETEST t1..t8（参数/计分；五连判定；夹吃规则与反例；夹吃满 5 对胜与满盘和棋；AI 取胜/挡威胁/抢先；AI 夹吃致胜；
 *   提示六类；坐标/走子撤销/确定性/候选合法性）。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';

interface PRes {
  idx: number;
  color: number;
  cap: number[];
  pairs: number;
  win: boolean;
  draw: boolean;
  savedP: number;
  savedA: number;
}

interface PHint {
  idx: number;
  kind: string;
  a: number;
  b: number;
}

@Component
export struct GPente {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pPairs: number = 0;
  @State private aPairs: number = 0;
  @State private turn: number = 0;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private moves: number = 0;
  @State private tickN: number = 0;
  @State private cells: string[] = [];

  private board: number[] = [];
  private sP: number = 0;
  private sA: number = 0;
  private diff: number = 2;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiSeq: number = 0;
  private outcome: number = 0;

  private rows: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8];
  private cols: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8];

  aboutToAppear(): void {
    console.info('LANGBG game=pente lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('pente');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('pente');
    console.info('RULESINTRO game=pente plays=' + String(ProgressStore.playsOf('pente')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 纯函数：坐标 / 常量 / 计分 ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private scoreFor(outcome: number): number { return outcome > 0 ? 100 : (outcome === 0 ? 40 : 20); }

  private coordName(idx: number): string {
    const r: number = Math.floor(idx / 9);
    const c: number = idx % 9;
    return String.fromCharCode(65 + c) + String(r + 1);
  }

  private parseCoord(s: string): number {
    if (s.length < 2) { return -1; }
    const c: number = s.charCodeAt(0) - 65;
    const r: number = Number(s.substring(1)) - 1;
    if (c < 0 || c > 8 || r < 0 || r > 8) { return -1; }
    return r * 9 + c;
  }

  private inB(r: number, c: number): boolean { return r >= 0 && r < 9 && c >= 0 && c < 9; }

  private sync(): void {
    const out: string[] = [];
    for (let i = 0; i < 81; i++) {
      out.push(this.board[i] === 1 ? '●' : (this.board[i] === 2 ? '○' : '·'));
    }
    this.cells = out;
    this.tickN += 1;
  }

  private reset(): void {
    this.aiSeq += 1;
    this.diff = GameDiff.of('pente');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.pPairs = 0; this.aPairs = 0;
    this.sP = 0; this.sA = 0;
    this.turn = 0;
    this.over = false;
    this.moves = 0;
    this.outcome = 0;
    this.board = [];
    for (let i = 0; i < 81; i++) { this.board.push(0); }
    this.msg = TG('九路棋盘，你执黑先手。落子后横、竖或斜线连成五子即胜；若把对方恰好两颗相邻棋子夹在自己两子之间，就吃掉这对；吃满 5 对（10 颗）也胜。棋盘下满无人达成则和棋。');
    this.startedAt = Date.now();
    this.sync();
    console.info('PENTE_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' p=0 a=0 target=5');
  }

  // ───────── 规则：候选 / 夹吃 / 落子 / 撤销 ─────────

  private candidates(): number[] {
    const out: number[] = [];
    let stones: number = 0;
    for (let i = 0; i < 81; i++) { if (this.board[i] !== 0) { stones += 1; } }
    if (stones === 0) { out.push(40); return out; }
    const mark: boolean[] = [];
    for (let i = 0; i < 81; i++) { mark.push(false); }
    for (let i = 0; i < 81; i++) {
      if (this.board[i] === 0) { continue; }
      const r0: number = Math.floor(i / 9); const c0: number = i % 9;
      for (let dr = -2; dr <= 2; dr++) {
        for (let dc = -2; dc <= 2; dc++) {
          const r: number = r0 + dr; const c: number = c0 + dc;
          if (this.inB(r, c) && this.board[r * 9 + c] === 0) { mark[r * 9 + c] = true; }
        }
      }
    }
    for (let i = 0; i < 81; i++) { if (mark[i]) { out.push(i); } }
    if (out.length === 0) { for (let i = 0; i < 81; i++) { if (this.board[i] === 0) { out.push(i); } } }
    return out;
  }

  /** 假设 color 落在空位 idx，会被夹吃的对方棋子下标（不修改棋盘） */
  private capturedBy(color: number, idx: number): number[] {
    const out: number[] = [];
    const opp: number = color === 1 ? 2 : 1;
    const r0: number = Math.floor(idx / 9); const c0: number = idx % 9;
    const drs: number[] = [0, 1, 1, 1];
    const dcs: number[] = [1, 0, 1, -1];
    for (let d = 0; d < 4; d++) {
      for (let sg = -1; sg <= 1; sg += 2) {
        const r1: number = r0 + drs[d] * sg; const c1: number = c0 + dcs[d] * sg;
        const r2: number = r0 + drs[d] * 2 * sg; const c2: number = c0 + dcs[d] * 2 * sg;
        const r3: number = r0 + drs[d] * 3 * sg; const c3: number = c0 + dcs[d] * 3 * sg;
        if (!this.inB(r1, c1) || !this.inB(r2, c2) || !this.inB(r3, c3)) { continue; }
        const i1: number = r1 * 9 + c1; const i2: number = r2 * 9 + c2; const i3: number = r3 * 9 + c3;
        if (this.board[i1] === opp && this.board[i2] === opp && this.board[i3] === color) {
          if (out.indexOf(i1) < 0) { out.push(i1); }
          if (out.indexOf(i2) < 0) { out.push(i2); }
        }
      }
    }
    return out;
  }

  /** 经过 (r,c) 的四方向同色最长连续数 ≥5 */
  private hasFiveAround(color: number, r0: number, c0: number): boolean {
    const drs: number[] = [0, 1, 1, 1];
    const dcs: number[] = [1, 0, 1, -1];
    for (let d = 0; d < 4; d++) {
      let n: number = 1;
      for (let sg = -1; sg <= 1; sg += 2) {
        let r: number = r0 + drs[d] * sg; let c: number = c0 + dcs[d] * sg;
        while (this.inB(r, c) && this.board[r * 9 + c] === color) { n += 1; r += drs[d] * sg; c += dcs[d] * sg; }
      }
      if (n >= 5) { return true; }
    }
    return false;
  }

  private hasAnyFive(color: number): boolean {
    for (let i = 0; i < 81; i++) { if (this.board[i] === color && this.hasFiveAround(color, Math.floor(i / 9), i % 9)) { return true; } }
    return false;
  }

  private fullBoard(): boolean {
    for (let i = 0; i < 81; i++) { if (this.board[i] === 0) { return false; } }
    return true;
  }

  /** 落子 + 立即夹吃 + 胜负判定；使用/更新 sP、sA（不直接改 @State）。返回 PRes 供 undoMove 还原。 */
  private applyMove(color: number, idx: number): PRes {
    const savedP: number = this.sP; const savedA: number = this.sA;
    const caps: number[] = this.capturedBy(color, idx);
    this.board[idx] = color;
    for (let i = 0; i < caps.length; i++) { this.board[caps[i]] = 0; }
    const pairs: number = Math.floor(caps.length / 2);
    if (pairs > 0) {
      if (color === 1) { this.sP += pairs; } else { this.sA += pairs; }
    }
    const myPairs: number = color === 1 ? this.sP : this.sA;
    let win: boolean = false;
    if (pairs > 0 && myPairs >= 5) { win = true; }
    if (!win && this.hasFiveAround(color, Math.floor(idx / 9), idx % 9)) { win = true; }
    const draw: boolean = !win && this.fullBoard();
    return { idx: idx, color: color, cap: caps, pairs: pairs, win: win, draw: draw, savedP: savedP, savedA: savedA };
  }

  private undoMove(res: PRes): void {
    const opp: number = res.color === 1 ? 2 : 1;
    for (let i = 0; i < res.cap.length; i++) { this.board[res.cap[i]] = opp; }
    this.board[res.idx] = 0;
    this.sP = res.savedP; this.sA = res.savedA;
  }

  // ───────── 评估与搜索（AI 为白=2，玩家为黑=1；AI 视角） ─────────

  private patternValue(len: number, open: number): number {
    if (len >= 5) { return 2000000; }
    if (len === 4) { return open === 2 ? 500000 : (open === 1 ? 60000 : 0); }
    if (len === 3) { return open === 2 ? 8000 : (open === 1 ? 800 : 0); }
    if (len === 2) { return open === 2 ? 150 : (open === 1 ? 20 : 0); }
    if (len === 1) { return open === 2 ? 2 : 0; }
    return 0;
  }

  private patternScore(color: number): number {
    const drs: number[] = [0, 1, 1, 1];
    const dcs: number[] = [1, 0, 1, -1];
    let total: number = 0;
    for (let d = 0; d < 4; d++) {
      const dr: number = drs[d]; const dc: number = dcs[d];
      for (let r = 0; r < 9; r++) {
        for (let c = 0; c < 9; c++) {
          if (this.board[r * 9 + c] !== color) { continue; }
          const pr: number = r - dr; const pc: number = c - dc;
          if (this.inB(pr, pc) && this.board[pr * 9 + pc] === color) { continue; }
          let len: number = 0; let rr: number = r; let cc: number = c; let open: number = 0;
          while (this.inB(rr, cc) && this.board[rr * 9 + cc] === color) { len += 1; rr += dr; cc += dc; }
          if (this.inB(pr, pc) && this.board[pr * 9 + pc] === 0) { open += 1; }
          if (this.inB(rr, cc) && this.board[rr * 9 + cc] === 0) { open += 1; }
          total += this.patternValue(len, open);
        }
      }
    }
    return total;
  }

  private evalRaw(): number {
    let v: number = this.patternScore(2) - this.patternScore(1) * 1.25;
    v += (this.sA - this.sP) * 2500;
    if (this.sA === 4) { v += 300000; }
    if (this.sP === 4) { v -= 600000; }
    return v;
  }

  /** 候选走法按 1 层评估排序（立即获胜置顶），最多返回 limit 个 */
  private orderMoves(color: number, limit: number): number[] {
    const cs: number[] = this.candidates();
    const sc: number[] = [];
    for (let i = 0; i < cs.length; i++) {
      const res: PRes = this.applyMove(color, cs[i]);
      let v: number = 0;
      if (res.win) { v = 1000000000; } else if (color === 2) { v = this.evalRaw(); } else { v = -this.evalRaw(); }
      this.undoMove(res);
      sc.push(v);
    }
    const out: number[] = [];
    const used: boolean[] = [];
    for (let i = 0; i < cs.length; i++) { used.push(false); }
    const n: number = Math.min(limit, cs.length);
    for (let k = 0; k < n; k++) {
      let bi: number = -1; let bv: number = -1e30;
      for (let i = 0; i < cs.length; i++) {
        if (!used[i] && sc[i] > bv) { bv = sc[i]; bi = i; }
      }
      if (bi < 0) { break; }
      used[bi] = true; out.push(cs[bi]);
    }
    return out;
  }

  private search(depth: number, side: number, alpha: number, beta: number): number {
    if (depth <= 0) { return this.evalRaw(); }
    const limit: number = depth >= 4 ? 14 : 8;
    const moves: number[] = this.orderMoves(side, limit);
    if (moves.length === 0) { return 0; }
    if (side === 2) {
      let best: number = -1000000000;
      for (let i = 0; i < moves.length; i++) {
        const res: PRes = this.applyMove(2, moves[i]);
        let v: number = 0;
        if (res.win) { v = 500000000 - (10 - depth) * 1000; }
        else if (res.draw) { v = 0; }
        else { v = this.search(depth - 1, 1, alpha, beta); }
        this.undoMove(res);
        if (v > best) { best = v; }
        if (best > alpha) { alpha = best; }
        if (alpha >= beta) { break; }
      }
      return best;
    }
    let best: number = 1000000000;
    for (let i = 0; i < moves.length; i++) {
      const res: PRes = this.applyMove(1, moves[i]);
      let v: number = 0;
      if (res.win) { v = -500000000 + (10 - depth) * 1000; }
      else if (res.draw) { v = 0; }
      else { v = this.search(depth - 1, 2, alpha, beta); }
      this.undoMove(res);
      if (v < best) { best = v; }
      if (best < beta) { beta = best; }
      if (alpha >= beta) { break; }
    }
    return best;
  }

  /** 简单档：只按己方收益选点（立即获胜优先），不评估对手威胁 → 会自然漏防 */
  private pickEasy(): number {
    const cs: number[] = this.candidates();
    let bestIdx: number = cs[0]; let bestV: number = -1e30;
    for (let i = 0; i < cs.length; i++) {
      const res: PRes = this.applyMove(2, cs[i]);
      let v: number = 0;
      if (res.win) { this.undoMove(res); return cs[i]; }
      else { v = this.patternScore(2) + this.sA * 8000; }
      this.undoMove(res);
      if (v > bestV) { bestV = v; bestIdx = cs[i]; }
    }
    return bestIdx;
  }

  /** AI 选点（白=2）。easy=自利1层；normal=2层 α-β；hard=4层 α-β。确定性（无随机）。 */
  private pickAiMove(diff: number): number {
    if (diff <= 0) { return this.pickEasy(); }
    const depth: number = diff === 1 ? 2 : 4;
    const moves: number[] = this.orderMoves(2, depth >= 4 ? 14 : 12);
    let bestIdx: number = moves[0]; let bestV: number = -1e30; let alpha: number = -1000000000;
    for (let i = 0; i < moves.length; i++) {
      const res: PRes = this.applyMove(2, moves[i]);
      if (res.win) { this.undoMove(res); return moves[i]; }
      let v: number = 0;
      if (res.draw) { v = 0; }
      else { v = this.search(depth - 1, 1, alpha, 1000000000); }
      this.undoMove(res);
      if (v > bestV) { bestV = v; bestIdx = moves[i]; }
      if (bestV > alpha) { alpha = bestV; }
    }
    return bestIdx;
  }

  // ───────── 提示 ─────────

  /** 当前棋盘上 color 的"下一手立即获胜"空位（五连或夹吃满 5 对） */
  private winCells(color: number): number[] {
    const out: number[] = [];
    const cs: number[] = this.candidates();
    for (let i = 0; i < cs.length; i++) {
      const res: PRes = this.applyMove(color, cs[i]);
      const w: boolean = res.win;
      this.undoMove(res);
      if (w) { out.push(cs[i]); }
    }
    return out;
  }

  private chooseHint(): PHint {
    const cs: number[] = this.candidates();
    // 1) 立即获胜
    for (let i = 0; i < cs.length; i++) {
      const res: PRes = this.applyMove(1, cs[i]);
      const w: boolean = res.win;
      this.undoMove(res);
      if (w) { return { idx: cs[i], kind: 'win', a: cs[i], b: cs[i] }; }
    }
    // 对手当前的立即获胜点（若已有，必须先处理；此时谈双杀无意义，可跳过扫描）
    const threats: number[] = this.winCells(2);
    // 2) 双杀：对手无立即获胜点时，找我下后有两个以上下一手必胜点的落点
    if (threats.length === 0) {
      for (let i = 0; i < cs.length; i++) {
        const res: PRes = this.applyMove(1, cs[i]);
        let ok: boolean = false; let wa: number = 0; let wb: number = 0;
        if (!res.win && !res.draw) {
          const mw: number[] = this.winCells(1);
          if (mw.length >= 2) { ok = true; wa = mw[0]; wb = mw[1]; }
        }
        this.undoMove(res);
        if (ok) { return { idx: cs[i], kind: 'fork', a: wa, b: wb }; }
      }
    }
    // 3) 对手已有立即获胜点：找能全部化解的一步；否则告警
    if (threats.length > 0) {
      for (let i = 0; i < cs.length; i++) {
        const res: PRes = this.applyMove(1, cs[i]);
        let ok: boolean = false;
        if (res.win) { ok = true; }
        else if (!res.draw) { const tw: number[] = this.winCells(2); ok = tw.length === 0; }
        this.undoMove(res);
        if (ok) { return { idx: cs[i], kind: 'block', a: threats[0], b: cs[i] }; }
      }
      return { idx: cs[0], kind: 'doomed', a: threats[0], b: cs[0] };
    }
    // 4) 优先夹吃
    for (let i = 0; i < cs.length; i++) {
      const res: PRes = this.applyMove(1, cs[i]);
      const pairs: number = res.pairs;
      this.undoMove(res);
      if (pairs > 0) { return { idx: cs[i], kind: 'capture', a: pairs, b: 0 }; }
    }
    // 5) 单层评估占点进攻
    const mv: number[] = this.orderMoves(1, 1);
    return { idx: mv[0], kind: 'attack', a: mv[0], b: 0 };
  }

  // ───────── 流程 ─────────

  private onCell(idx: number): void {
    if (this.over || this.turn !== 0 || this.board[idx] !== 0) { return; }
    Haptics.tap();
    this.aiSeq += 1;
    const res: PRes = this.applyMove(1, idx);
    this.sync();
    this.pPairs = this.sP; this.aPairs = this.sA;
    this.moves += 1;
    const nm: string = this.coordName(idx);
    console.info('PENTE_MOVE who=player move=' + nm + ' cap=' + String(res.cap.length) + ' p=' + String(this.pPairs) + ' a=' + String(this.aPairs) + ' moves=' + String(this.moves));
    if (res.pairs > 0) {
      this.msg = TG2('你下在 {0}，夹吃 {1} 颗白子！', nm, res.cap.length);
    } else {
      this.msg = TG2('你下在 {0}。', nm);
    }
    if (res.win) { this.finish(1); return; }
    if (res.draw) { this.finish(0); return; }
    this.turn = 1;
    this.msg = TG('电脑思考中…');
    this.sync();
    this.scheduleAi(380);
  }

  private scheduleAi(delay: number): void {
    const tk: number = this.aiSeq + 1;
    this.aiSeq = tk;
    setTimeout(() => {
      if (tk === this.aiSeq && !this.over && !this.testing && this.turn === 1) { this.aiStep(); }
    }, delay);
  }

  private aiStep(): void {
    if (this.over || this.turn !== 1) { return; }
    const t0: number = Date.now();
    const idx: number = this.pickAiMove(this.diff);
    const thinkMs: number = Date.now() - t0;
    if (idx < 0 || this.board[idx] !== 0) { return; }
    const res: PRes = this.applyMove(2, idx);
    this.sync();
    this.pPairs = this.sP; this.aPairs = this.sA;
    this.moves += 1;
    const nm: string = this.coordName(idx);
    console.info('PENTE_AI diff=' + String(this.diff) + ' move=' + nm + ' cap=' + String(res.cap.length) + ' p=' + String(this.pPairs) + ' a=' + String(this.aPairs) + ' moves=' + String(this.moves) + ' ms=' + String(thinkMs));
    if (res.pairs > 0) {
      this.msg = TG2('电脑下在 {0}，夹吃 {1} 颗黑子！', nm, res.cap.length);
    } else {
      this.msg = TG2('电脑下在 {0}。', nm);
    }
    if (res.win) { this.finish(-1); return; }
    if (res.draw) { this.finish(0); return; }
    this.turn = 0;
    this.sync();
  }

  private finish(outcome: number): void {
    this.aiSeq += 1;
    this.over = true;
    this.outcome = outcome;
    if (outcome > 0) { this.msg = TG('你达成五连或吃满 5 对，赢了！🎉'); }
    else if (outcome === 0) { this.msg = TG('棋盘下满，双方都未达成条件，和棋。'); }
    else { this.msg = TG('电脑达成五连或吃满 5 对，这次它赢了，再来一局？'); }
    const score: number = this.scoreFor(outcome);
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const solved: boolean = outcome > 0;
    const winner: string = outcome > 0 ? 'player' : (outcome === 0 ? 'draw' : 'ai');
    this.sync();
    console.info('PENTE_END solved=' + String(solved) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' moves=' + String(this.moves) + ' pPairs=' + String(this.pPairs) + ' aPairs=' + String(this.aPairs) + ' winner=' + winner + ' hintsUsed=' + String(hintsUsed));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'pente', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hint(): void {
    if (this.over || this.turn !== 0) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.sync();
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    // 提示期间使用与真实状态一致的 sP/sA 副本
    this.sP = this.pPairs; this.sA = this.aPairs;
    const h: PHint = this.chooseHint();
    const nm: string = this.coordName(h.idx);
    if (h.kind === 'win') {
      this.msg = TG2('提示：下在 {0} 可直接达成五连或吃满 5 对，立即获胜！', nm);
    } else if (h.kind === 'fork') {
      this.msg = TG2('提示：下在 {0} 制造双重威胁（{1} 与 {2} 都是下一手必胜点），电脑只能挡一个。', nm, this.coordName(h.a), this.coordName(h.b));
    } else if (h.kind === 'block') {
      this.msg = TG2('提示：电脑下一手在 {0} 就能获胜，请下在 {1} 挡住（或夹吃化解）。', this.coordName(h.a), nm);
    } else if (h.kind === 'doomed') {
      this.msg = TG2('提示：电脑下一手在 {0} 就能获胜，已难以同时阻止，尽力一搏吧。', this.coordName(h.a));
    } else if (h.kind === 'capture') {
      this.msg = TG2('提示：下在 {0} 可夹吃对方两颗棋子，向吃满 5 对再进一步。', nm);
    } else {
      this.msg = TG2('提示：建议下在 {0}，既扩大自己的连线，也压缩电脑的空间。', nm);
    }
    this.sync();
    console.info('PENTE_HINT kind=' + h.kind + ' move=' + nm + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 自测 ─────────

  private clearBoard(): void {
    for (let i = 0; i < 81; i++) { this.board[i] = 0; }
    this.sP = 0; this.sA = 0; this.pPairs = 0; this.aPairs = 0;
  }

  private put(color: number, coords: string[]): void {
    for (let i = 0; i < coords.length; i++) {
      const idx: number = this.parseCoord(coords[i]);
      if (idx >= 0) { this.board[idx] = color; }
    }
  }

  /** 对称夹具：按 (2r+c)%4<2 填满 81 格的黑白图案（行/列/两斜线均无五连） */
  private fillDrawPattern(): void {
    for (let r = 0; r < 9; r++) {
      for (let c = 0; c < 9; c++) {
        this.board[r * 9 + c] = ((2 * r + c) % 4) < 2 ? 1 : 2;
      }
    }
  }

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 参数与计分
    const t1: boolean = this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1
      && this.scoreFor(1) === 100 && this.scoreFor(0) === 40 && this.scoreFor(-1) === 20
      && this.coordName(0) === 'A1' && this.coordName(80) === 'I9' && this.coordName(40) === 'E5';
    // t2 五连判定（横/竖/两斜/长连；四连不算）
    this.clearBoard(); this.put(1, ['A1', 'B1', 'C1', 'D1']);
    const h1: boolean = !this.hasAnyFive(1);
    const resH: PRes = this.applyMove(1, 4); const h2: boolean = resH.win && resH.draw === false; this.undoMove(resH);
    this.clearBoard(); this.put(1, ['A1', 'A2', 'A3', 'A4']); const resV: PRes = this.applyMove(1, this.parseCoord('A5')); const h3: boolean = resV.win; this.undoMove(resV);
    this.clearBoard(); this.put(1, ['A1', 'B2', 'C3', 'D4']); const resD: PRes = this.applyMove(1, this.parseCoord('E5')); const h4: boolean = resD.win; this.undoMove(resD);
    this.clearBoard(); this.put(1, ['E1', 'D2', 'C3', 'B4']); const resA: PRes = this.applyMove(1, this.parseCoord('A5')); const h5: boolean = resA.win; this.undoMove(resA);
    this.clearBoard(); this.put(1, ['A1', 'B1', 'C1', 'D1', 'E1', 'F1']);
    const h6: boolean = this.hasAnyFive(1) && this.hasFiveAround(1, 0, 5);
    const t2: boolean = h1 && h2 && h3 && h4 && h5 && h6;
    // t3 夹吃规则与反例
    this.clearBoard(); this.put(1, ['B1']); this.put(2, ['C1', 'D1']);
    const cap1: number[] = this.capturedBy(1, this.parseCoord('E1'));
    const c1: boolean = cap1.length === 2 && cap1.indexOf(this.parseCoord('C1')) >= 0 && cap1.indexOf(this.parseCoord('D1')) >= 0;
    this.clearBoard(); this.put(1, ['B2']); this.put(2, ['C3', 'D4']);
    const c2: boolean = this.capturedBy(1, this.parseCoord('E5')).length === 2;
    this.clearBoard(); this.put(1, ['B1']); this.put(2, ['B2', 'B3']);
    const c3: boolean = this.capturedBy(1, this.parseCoord('B4')).length === 2;
    this.clearBoard(); this.put(1, ['B1']); this.put(2, ['C1']);
    const c4: boolean = this.capturedBy(1, this.parseCoord('D1')).length === 0;
    this.clearBoard(); this.put(2, ['A1', 'B1']);
    const c5: boolean = this.capturedBy(1, this.parseCoord('C1')).length === 0;
    this.clearBoard(); this.put(1, ['B1']); this.put(2, ['C1', 'D1', 'E1']);
    const c6: boolean = this.capturedBy(1, this.parseCoord('F1')).length === 0;
    this.clearBoard(); this.put(1, ['A1', 'D1', 'G1']); this.put(2, ['B1', 'C1', 'E1', 'F1']);
    const cap7: number[] = this.capturedBy(1, this.parseCoord('D1'));
    const c7: boolean = cap7.length === 4;
    const t3: boolean = c1 && c2 && c3 && c4 && c5 && c6 && c7;
    // t4 夹吃满 5 对立即获胜 + 满盘和棋
    this.clearBoard(); this.put(1, ['B1']); this.put(2, ['C1', 'D1']); this.sP = 4; this.sA = 2;
    const resW: PRes = this.applyMove(1, this.parseCoord('E1'));
    const w1: boolean = resW.win && resW.pairs === 1 && this.sP === 5; this.undoMove(resW);
    const w2: boolean = this.sP === 4 && this.sA === 2 && this.board[this.parseCoord('C1')] === 2 && this.board[this.parseCoord('E1')] === 0;
    this.clearBoard(); this.fillDrawPattern(); this.board[2] = 0; this.sP = 0; this.sA = 0;
    const patOK: boolean = !this.hasAnyFive(1) && !this.hasAnyFive(2);
    const resDraw: PRes = this.applyMove(1, 2);
    const d1: boolean = resDraw.draw && !resDraw.win && resDraw.pairs === 0 && this.sP === 0;
    this.undoMove(resDraw);
    const t4: boolean = w1 && w2 && patOK && d1;
    // t5 AI：立即取胜 / 挡住对手四连 / 先取胜再考虑防守
    this.clearBoard(); this.put(2, ['A1', 'A2', 'A3', 'A4']); this.put(1, ['I9']);
    const aiW0: number = this.pickAiMove(0); const aiW1: number = this.pickAiMove(1); const aiW2: number = this.pickAiMove(2);
    const bw: boolean = aiW0 === this.parseCoord('A5') && aiW1 === this.parseCoord('A5') && aiW2 === this.parseCoord('A5');
    this.clearBoard(); this.put(1, ['A1', 'B1', 'C1', 'D1']); this.put(2, ['E5', 'F6']);
    const rBlock1: PRes = this.applyMove(2, this.pickAiMove(1));
    const afterB1: number[] = this.winCells(1); this.undoMove(rBlock1);
    const blk1: boolean = afterB1.length === 0;
    const rBlock2: PRes = this.applyMove(2, this.pickAiMove(2));
    const afterB2: number[] = this.winCells(1); this.undoMove(rBlock2);
    const blk2: boolean = afterB2.length === 0;
    this.clearBoard(); this.put(2, ['A9', 'B9', 'C9', 'D9']); this.put(1, ['A1', 'B1', 'C1', 'D1']);
    const pref: boolean = this.pickAiMove(1) === this.parseCoord('E9') && this.pickAiMove(2) === this.parseCoord('E9');
    const t5: boolean = bw && blk1 && blk2 && pref;
    // t6 AI 夹吃致胜（已有 4 对，落子夹吃第 5 对）
    this.clearBoard(); this.put(2, ['B1']); this.put(1, ['C1', 'D1', 'I9']); this.sA = 4; this.sP = 0;
    const cw0: number = this.pickAiMove(0); const cw1: number = this.pickAiMove(1); const cw2: number = this.pickAiMove(2);
    const t6: boolean = cw0 === this.parseCoord('E1') && cw1 === this.parseCoord('E1') && cw2 === this.parseCoord('E1');
    // t7 提示六类
    this.clearBoard(); this.put(1, ['A1', 'B1', 'C1', 'D1']);
    const hWin: PHint = this.chooseHint(); const hw: boolean = hWin.kind === 'win' && hWin.idx === this.parseCoord('E1');
    this.clearBoard(); this.put(1, ['C1', 'D1', 'E1']);
    const hFork: PHint = this.chooseHint();
    let fk: boolean = hFork.kind === 'fork';
    if (fk) {
      const rf: PRes = this.applyMove(1, hFork.idx); const mw: number[] = this.winCells(1); const tw: number[] = this.winCells(2); this.undoMove(rf);
      fk = mw.length >= 2 && tw.length === 0 && hFork.idx !== this.parseCoord('C1');
    }
    this.clearBoard(); this.put(2, ['A1', 'B1', 'C1', 'D1']); this.put(1, ['E5']);
    const hBlk: PHint = this.chooseHint();
    let bk: boolean = hBlk.kind === 'block';
    if (bk) {
      const rb: PRes = this.applyMove(1, hBlk.idx); const tw2: number[] = this.winCells(2); this.undoMove(rb);
      bk = tw2.length === 0;
    }
    this.clearBoard(); this.put(2, ['C1', 'D1', 'E1', 'F1']); this.put(1, ['A5', 'I5']);
    const hDoom: PHint = this.chooseHint(); const dm: boolean = hDoom.kind === 'doomed';
    this.clearBoard(); this.put(1, ['B2']); this.put(2, ['C2', 'D2', 'I9']);
    const hCap: PHint = this.chooseHint(); const cp: boolean = hCap.kind === 'capture' && hCap.idx === this.parseCoord('E2');
    this.clearBoard(); this.put(1, ['E5']); this.put(2, ['D4', 'F6']);
    const hAtk: PHint = this.chooseHint(); const at: boolean = hAtk.kind === 'attack' && this.board[hAtk.idx] === 0;
    const t7: boolean = hw && fk && bk && dm && cp && at;
    // t8 坐标/撤销/候选/确定性
    let rc: boolean = true;
    for (let i = 0; i < 81; i++) { if (this.parseCoord(this.coordName(i)) !== i) { rc = false; } }
    this.clearBoard(); this.put(1, ['B1']); this.put(2, ['C1', 'D1']);
    const before: number[] = this.board.slice();
    const rTest: PRes = this.applyMove(1, this.parseCoord('E1'));
    const applied: boolean = this.board[this.parseCoord('E1')] === 1 && this.board[this.parseCoord('C1')] === 0 && this.sP === 1;
    this.undoMove(rTest);
    let same: boolean = this.sP === 0 && this.sA === 0;
    for (let i = 0; i < 81; i++) { if (this.board[i] !== before[i]) { same = false; } }
    this.clearBoard(); this.put(1, ['E5']);
    const cands: number[] = this.candidates(); let legal: boolean = cands.length > 0;
    for (let i = 0; i < cands.length; i++) { if (this.board[cands[i]] !== 0) { legal = false; } }
    const dA: number = this.pickAiMove(1); const dB: number = this.pickAiMove(1);
    const det: boolean = dA === dB && this.board[dA] === 0;
    this.clearBoard();
    const emptyMove: boolean = this.pickAiMove(1) === 40;
    const t8: boolean = rc && applied && same && legal && det && emptyMove;
    this.testing = false;
    this.sP = 0; this.sA = 0; this.pPairs = 0; this.aPairs = 0;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('PENTETEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8)
      + ' ms=' + String(Date.now() - t0));
  }

  // ───────── 界面 ─────────

  private glyphAt(i: number): string {
    return i < this.cells.length ? this.cells[i] : '·';
  }

  private rowKey(r: number): string {
    let s: string = '';
    for (let c = 0; c < 9; c++) { s += this.glyphAt(r * 9 + c); }
    return s;
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC753：语言文化背景推广批次3——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC747：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC728：豆包CLI原生原创水粉插画《水獭的发光石子》。只在已读紧凑态置于操作区下方作无字纯装饰；不参与规则/判定/点击，展开长规则时隐藏。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.pente_otter_luminous_stones_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('五子夹吃')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).maxLines(1)
        Text(TG('连五或吃 5 对胜')).fontSize(FontSize.sm).fontColor(Palette.violet).textAlign(TextAlign.End).layoutWeight(1).maxLines(2)
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Text(TG2('你 黑 · 吃 {0} 对', this.pPairs)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 6, bottom: 6 }).backgroundColor(this.theme.surfaceAlt).borderRadius(12)
        Text(TG2('电脑 白 · 吃 {0} 对', this.aPairs)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 6, bottom: 6 }).backgroundColor(this.theme.surfaceAlt).borderRadius(12)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(this.over ? TG('本局结束') : (this.turn === 0 ? TG('你的回合') : TG('电脑回合'))).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Column({ space: 0 }) {
        ForEach(this.rows, (r: number) => {
          Row({ space: 0 }) {
            ForEach(this.cols, (c: number) => {
              Stack({ alignContent: Alignment.Center }) {
                if (this.glyphAt(r * 9 + c) === '●') {
                  Circle({ width: 23, height: 23 }).fill('#0F172A').stroke('#94A3B8').strokeWidth(1.4)
                  Text('●').fontSize(15).fontColor('#0F172A').width(30).height(30).textAlign(TextAlign.Center).lineHeight(30)
                } else if (this.glyphAt(r * 9 + c) === '○') {
                  Circle({ width: 23, height: 23 }).fill('#F8FAFC').stroke('#64748B').strokeWidth(1.4)
                  Text('○').fontSize(15).fontColor('#F8FAFC').width(30).height(30).textAlign(TextAlign.Center).lineHeight(30)
                } else {
                  Text('·').fontSize(15).fontWeight(FontWeight.Bold).fontColor(this.theme.inkSoft).width(30).height(30).textAlign(TextAlign.Center).lineHeight(30)
                }
              }
              .width(30).height(30)
              .onClick(() => { this.onCell(r * 9 + c); })
            }, (c: number) => String(c) + ':' + this.glyphAt(r * 9 + c))
          }
        }, (r: number) => String(r) + ':' + this.rowKey(r))
      }
      .backgroundColor(this.theme.surfaceAlt).borderRadius(14).padding(6)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(6)
        .width('100%').textAlign(TextAlign.Center)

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
        Text(TG('规则：9×9，你执黑先下。横/竖/斜连成五子胜；落子后把对方恰好两颗相邻子夹在自己的两子间即吃掉，吃满 5 对（10 颗）也胜；下满无人达成则和棋。电脑：简单（提示 3，浅层）、普通（提示 2，两步）、困难（提示 1，四层 α-β），只读公开棋盘。胜 100、和 40、负 20 分。'))
          .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(14)
      }


    }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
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
