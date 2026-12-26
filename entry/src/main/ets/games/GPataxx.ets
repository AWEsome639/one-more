/**
 * 吸格棋 / Ataxx（#432，经典翻转策略棋；BOARD）
 *
 * 规则：7×7 棋盘（列 A–G 自左向右，行 1–7 自上向下）。开局四角各一子：白（电脑）占左上 A1 与右下 G7，
 *   黑（玩家）占右上 G1 与左下 A7；玩家执黑先手，电脑执白。
 *   每步移动一枚己方棋子到空格，二选一：① 克隆（clone）：移到切比雪夫距离 1 的相邻空格，原位保留、落点新生（己方 +1 子）；
 *   ② 跳跃（jump）：移到恰好距离 2 的空格（横/竖/斜/马步均可），原位腾空、落点归己（己方子数不变）。
 *   落点必须是空格。落子后，落点周围 8 格内所有相邻敌子立即翻成己色（只翻与落点相邻的敌子；原位旁的敌子不受影响）。
 *   无合法步者必须过手（pass）；棋盘下满或双方都无合法步时终局：子多者胜，相等则和棋。
 * 难度（GameDiff.of('ataxx')）：简单/提示3（1 层直观评估）；普通/提示2（2 层 α-β）；困难/提示1（3 层 α-β，评估子力/边角/机动/暴露风险）。
 *   AI 只读公开棋盘、确定性无随机；不作弊，也不故意送子。
 * 提示：能立即锁定胜局的终局步（win）→ 其余按「翻转收益 + 克隆/边角/评估」综合最高的一步（jump/flip/clone）→ 无步可走（none）。
 * 计分：玩家胜 100，和 40，负 20；solved=玩家胜（和棋 false）。
 * 日志：ATAXX_START diff hints p=2 a=2 moves=0；ATAXX_MOVE who=player from=G1 to=F1 kind=clone flips=0 p=3 a=2 moves=1；
 *   ATAXX_AI diff=1 from=A1 to=B1 kind=jump flips=1 p=3 a=2 moves=2 ms=…；ATAXX_PASS who=ai|player；
 *   ATAXX_HINT kind=win|flip|clone|jump|none from=… to=… flips=… hintsLeft=…；
 *   ATAXX_END solved score diff moves p a winner=player|ai|draw hintsUsed。p/a 为终局黑/白子数。
 * 自测：ATAXXTEST t1..t8（参数/坐标/初始摆法与 16 步；克隆与落点翻转；跳跃腾空与翻转；8 方向全翻与距离/占位合法性；
 *   AI 三档合法/确定性/翻转偏好/终局取胜步；提示五类与合法性；过手/满盘终局/胜负映射；应用撤销与计数复原）。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';

interface AtaMove {
  from: number;
  to: number;
  kind: string;
  flips: number;
}

interface AtaRes {
  from: number;
  to: number;
  kind: string;
  flips: number[];
}

interface AtaHint {
  from: number;
  to: number;
  kind: string;
  flips: number;
}

@Component
export struct GPataxx {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pPieces: number = 2;
  @State private aPieces: number = 2;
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
  @State private selected: number = -1;
  @State private hintTo: number = -1;

  private board: number[] = [];
  private diff: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiSeq: number = 0;
  private outcome: number = 0;

  private rows: number[] = [0, 1, 2, 3, 4, 5, 6];
  private cols: number[] = [0, 1, 2, 3, 4, 5, 6];

  aboutToAppear(): void {
    console.info('LANGBG game=ataxx lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('ataxx');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('ataxx');
    console.info('RULESINTRO game=ataxx plays=' + String(ProgressStore.playsOf('ataxx')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    this.reset();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.reset(); }

  // ───────── 纯函数：坐标 / 计分 / 棋盘 ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private scoreFor(outcome: number): number { return outcome > 0 ? 100 : (outcome === 0 ? 40 : 20); }

  private outcomeOf(p: number, a: number): number { return p > a ? 1 : (p === a ? 0 : -1); }

  private coordName(idx: number): string {
    const r: number = Math.floor(idx / 7);
    const c: number = idx % 7;
    return String.fromCharCode(65 + c) + String(r + 1);
  }

  private parseCoord(s: string): number {
    if (s.length < 2) { return -1; }
    const c: number = s.charCodeAt(0) - 65;
    const r: number = Number(s.substring(1)) - 1;
    if (c < 0 || c > 6 || r < 0 || r > 6) { return -1; }
    return r * 7 + c;
  }

  private inB(r: number, c: number): boolean { return r >= 0 && r < 7 && c >= 0 && c < 7; }

  private dist(a: number, b: number): number {
    const ra: number = Math.floor(a / 7); const ca: number = a % 7;
    const rb: number = Math.floor(b / 7); const cb: number = b % 7;
    return Math.max(Math.abs(ra - rb), Math.abs(ca - cb));
  }

  private countOf(color: number): number {
    let n: number = 0;
    for (let i = 0; i < 49; i++) { if (this.board[i] === color) { n += 1; } }
    return n;
  }

  private boardFull(): boolean {
    for (let i = 0; i < 49; i++) { if (this.board[i] === 0) { return false; } }
    return true;
  }

  private sync(): void {
    const out: string[] = [];
    let p: number = 0; let a: number = 0;
    for (let i = 0; i < 49; i++) {
      if (this.board[i] === 1) { out.push('●'); p += 1; }
      else if (this.board[i] === 2) { out.push('○'); a += 1; }
      else { out.push('·'); }
    }
    this.cells = out;
    this.pPieces = p; this.aPieces = a;
    this.tickN += 1;
  }

  private reset(): void {
    this.aiSeq += 1;
    this.diff = GameDiff.of('ataxx');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.turn = 0;
    this.over = false;
    this.moves = 0;
    this.outcome = 0;
    this.selected = -1;
    this.hintTo = -1;
    this.board = [];
    for (let i = 0; i < 49; i++) { this.board.push(0); }
    this.board[0] = 2; this.board[48] = 2;
    this.board[6] = 1; this.board[42] = 1;
    this.msg = TG('7×7 棋盘，你执黑先手。每步可把一枚黑子克隆到相邻空格（原位保留）或跳到两格外的空格（原位腾空）；落点周围 8 格内的白子会全部翻成黑子。棋盘下满或双方无子可走时，子多者胜；相等则和棋。');
    this.startedAt = Date.now();
    this.sync();
    console.info('ATAXX_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' p=2 a=2 moves=0');
  }

  // ───────── 规则：合法步 / 翻转 / 应用 / 撤销 ─────────

  /** 落点 to 周围 8 格中，会被 color 翻成己色的对方棋子数（落子前计数，仅与 to 相邻的敌子有关） */
  private countFlip(color: number, to: number): number {
    const opp: number = color === 1 ? 2 : 1;
    const r0: number = Math.floor(to / 7); const c0: number = to % 7;
    let n: number = 0;
    for (let dr = -1; dr <= 1; dr++) {
      for (let dc = -1; dc <= 1; dc++) {
        if (dr === 0 && dc === 0) { continue; }
        const r: number = r0 + dr; const c: number = c0 + dc;
        if (this.inB(r, c) && this.board[r * 7 + c] === opp) { n += 1; }
      }
    }
    return n;
  }

  /** color 全部合法步：任意己方棋子 → 空格，距离 1=clone，距离 2=jump（固定 from/to 升序，确定性） */
  private movesOf(color: number): AtaMove[] {
    const out: AtaMove[] = [];
    for (let from = 0; from < 49; from++) {
      if (this.board[from] !== color) { continue; }
      for (let to = 0; to < 49; to++) {
        if (this.board[to] !== 0) { continue; }
        const d: number = this.dist(from, to);
        if (d === 1) {
          out.push({ from: from, to: to, kind: 'clone', flips: this.countFlip(color, to) });
        } else if (d === 2) {
          out.push({ from: from, to: to, kind: 'jump', flips: this.countFlip(color, to) });
        }
      }
    }
    return out;
  }

  private hasMove(color: number): boolean {
    for (let from = 0; from < 49; from++) {
      if (this.board[from] !== color) { continue; }
      const r0: number = Math.floor(from / 7); const c0: number = from % 7;
      for (let dr = -2; dr <= 2; dr++) {
        for (let dc = -2; dc <= 2; dc++) {
          if (dr === 0 && dc === 0) { continue; }
          const d: number = Math.max(Math.abs(dr), Math.abs(dc));
          if (d !== 1 && d !== 2) { continue; }
          const r: number = r0 + dr; const c: number = c0 + dc;
          if (this.inB(r, c) && this.board[r * 7 + c] === 0) { return true; }
        }
      }
    }
    return false;
  }

  private isLegalMove(color: number, from: number, to: number): boolean {
    if (from < 0 || from > 48 || to < 0 || to > 48 || from === to) { return false; }
    if (this.board[from] !== color || this.board[to] !== 0) { return false; }
    const d: number = this.dist(from, to);
    return d === 1 || d === 2;
  }

  private isTerminal(): boolean {
    if (this.boardFull()) { return true; }
    return !this.hasMove(1) && !this.hasMove(2);
  }

  /** 玩家直接点空格时的自动起点：优先相邻黑子克隆，否则两格外黑子跳跃；固定升序 */
  private bestSourceFor(to: number, color: number): number {
    let jumpFrom: number = -1;
    for (let from = 0; from < 49; from++) {
      if (this.board[from] !== color) { continue; }
      const d: number = this.dist(from, to);
      if (d === 1) { return from; }
      if (d === 2 && jumpFrom < 0) { jumpFrom = from; }
    }
    return jumpFrom;
  }

  private applyMove(from: number, to: number): AtaRes {
    const color: number = this.board[from];
    const d: number = this.dist(from, to);
    const kind: string = d === 1 ? 'clone' : 'jump';
    const opp: number = color === 1 ? 2 : 1;
    const flips: number[] = [];
    const r0: number = Math.floor(to / 7); const c0: number = to % 7;
    for (let dr = -1; dr <= 1; dr++) {
      for (let dc = -1; dc <= 1; dc++) {
        if (dr === 0 && dc === 0) { continue; }
        const r: number = r0 + dr; const c: number = c0 + dc;
        if (this.inB(r, c) && this.board[r * 7 + c] === opp) { flips.push(r * 7 + c); }
      }
    }
    if (kind === 'jump') { this.board[from] = 0; }
    this.board[to] = color;
    for (let i = 0; i < flips.length; i++) { this.board[flips[i]] = color; }
    return { from: from, to: to, kind: kind, flips: flips };
  }

  private undoMove(res: AtaRes): void {
    const color: number = this.board[res.to];
    const opp: number = color === 1 ? 2 : 1;
    for (let i = 0; i < res.flips.length; i++) { this.board[res.flips[i]] = opp; }
    this.board[res.to] = 0;
    this.board[res.from] = color;
  }

  // ───────── 评估与搜索（AI 为白=2，玩家为黑=1；评估从 AI 视角） ─────────

  /** 局面评估（AI=白视角）：子力差 ×100 + 边角 + 机动(相邻空格) ×3 − 暴露风险 ×18 */
  private evalBoard(): number {
    let w: number = 0; let b: number = 0; let pos: number = 0;
    for (let i = 0; i < 49; i++) {
      const v: number = this.board[i];
      if (v === 0) { continue; }
      if (v === 2) { w += 1; } else { b += 1; }
      const r: number = Math.floor(i / 7); const c: number = i % 7;
      const corner: boolean = (r === 0 || r === 6) && (c === 0 || c === 6);
      const edge: boolean = r === 0 || r === 6 || c === 0 || c === 6;
      const bonus: number = corner ? 24 : (edge ? 5 : 0);
      if (v === 2) { pos += bonus; } else { pos -= bonus; }
    }
    let mob: number = 0; let expo: number = 0;
    for (let i = 0; i < 49; i++) {
      if (this.board[i] !== 0) { continue; }
      const r0: number = Math.floor(i / 7); const c0: number = i % 7;
      let wAdj: number = 0; let bAdj: number = 0;
      for (let dr = -1; dr <= 1; dr++) {
        for (let dc = -1; dc <= 1; dc++) {
          if (dr === 0 && dc === 0) { continue; }
          const r: number = r0 + dr; const c: number = c0 + dc;
          if (!this.inB(r, c)) { continue; }
          const v: number = this.board[r * 7 + c];
          if (v === 2) { wAdj += 1; } else if (v === 1) { bAdj += 1; }
        }
      }
      if (wAdj > 0) { mob += 1; }
      if (bAdj > 0) { mob -= 1; }
      // 该空格可被对方克隆落子时，己方相邻棋子会被翻：bAdj>0 表示黑可落此处翻白 wAdj；wAdj>0 表示白可落此处翻黑 bAdj
      if (bAdj > 0) { expo += wAdj; }
      if (wAdj > 0) { expo -= bAdj; }
    }
    return (w - b) * 100 + pos + mob * 3 - expo * 18;
  }

  /** 终局值（白视角）：白多则大胜，和 0，负 −大负 */
  private terminalValue(): number {
    const w: number = this.countOf(2); const b: number = this.countOf(1);
    if (w > b) { return 1000000; }
    if (w === b) { return 0; }
    return -1000000;
  }

  /** 走法排序：己方视角静态价值 = 翻转 ×400 + 克隆 +90 + 落点边角分；返回前 limit 个（固定顺序打破平手） */
  private orderMoves(color: number, limit: number): AtaMove[] {
    const all: AtaMove[] = this.movesOf(color);
    const n: number = all.length;
    const out: AtaMove[] = [];
    if (n === 0 || limit <= 0) { return out; }
    const scores: number[] = [];
    for (let i = 0; i < n; i++) {
      const m: AtaMove = all[i];
      const r: number = Math.floor(m.to / 7); const c: number = m.to % 7;
      const corner: boolean = (r === 0 || r === 6) && (c === 0 || c === 6);
      const edge: boolean = r === 0 || r === 6 || c === 0 || c === 6;
      let s: number = m.flips * 400 + (m.kind === 'clone' ? 90 : 0) + (corner ? 24 : (edge ? 5 : 0));
      if (color === 1) { s = m.flips * 400 + (m.kind === 'clone' ? 90 : 0) + (corner ? 24 : (edge ? 5 : 0)); }
      scores.push(s);
    }
    const used: boolean[] = [];
    for (let i = 0; i < n; i++) { used.push(false); }
    const take: number = Math.min(limit, n);
    for (let k = 0; k < take; k++) {
      let bi: number = -1; let bs: number = -1e18;
      for (let i = 0; i < n; i++) {
        if (!used[i] && scores[i] > bs) { bs = scores[i]; bi = i; }
      }
      if (bi < 0) { break; }
      used[bi] = true;
      out.push(all[bi]);
    }
    return out;
  }

  private search(depth: number, side: number, alpha: number, beta: number): number {
    if (depth <= 0) { return this.evalBoard(); }
    const other: number = side === 1 ? 2 : 1;
    const cap: number = depth >= 2 ? 9 : 12;
    const moves: AtaMove[] = this.orderMoves(side, cap);
    if (moves.length === 0) {
      if (!this.hasMove(other)) { return this.evalBoard(); }
      return this.search(depth - 1, other, alpha, beta);
    }
    if (side === 2) {
      let best: number = -1e9; let a: number = alpha;
      for (let i = 0; i < moves.length; i++) {
        const res: AtaRes = this.applyMove(moves[i].from, moves[i].to);
        const v: number = this.search(depth - 1, 1, a, beta);
        this.undoMove(res);
        if (v > best) { best = v; }
        if (best > a) { a = best; }
        if (a >= beta) { break; }
      }
      return best;
    } else {
      let best: number = 1e9; let b: number = beta;
      for (let i = 0; i < moves.length; i++) {
        const res: AtaRes = this.applyMove(moves[i].from, moves[i].to);
        const v: number = this.search(depth - 1, 2, alpha, b);
        this.undoMove(res);
        if (v < best) { best = v; }
        if (best < b) { b = best; }
        if (alpha >= b) { break; }
      }
      return best;
    }
  }

  /** 简单档：1 层直觉评估（终局直接按胜负值；否则取白视角评估最高的一步） */
  private pickEasy(): AtaMove {
    const moves: AtaMove[] = this.movesOf(2);
    if (moves.length === 0) { return { from: -1, to: -1, kind: 'none', flips: 0 }; }
    let best: AtaMove = moves[0]; let bestV: number = -1e18;
    for (let i = 0; i < moves.length; i++) {
      const res: AtaRes = this.applyMove(moves[i].from, moves[i].to);
      let v: number = 0;
      if (this.isTerminal()) { v = this.terminalValue(); } else { v = this.evalBoard(); }
      this.undoMove(res);
      if (v > bestV) { bestV = v; best = moves[i]; }
    }
    return best;
  }

  /** AI 选步（白=2）。easy=1 层；normal=2 层 α-β；hard=3 层 α-β；确定性。无步则返回 from=-1。 */
  private pickAiMove(diff: number): AtaMove {
    if (diff <= 0) { return this.pickEasy(); }
    const depth: number = diff === 1 ? 2 : 3;
    const moves: AtaMove[] = this.orderMoves(2, 14);
    if (moves.length === 0) { return { from: -1, to: -1, kind: 'none', flips: 0 }; }
    let best: AtaMove = moves[0]; let bestV: number = -1e18; let alpha: number = -1000000000;
    for (let i = 0; i < moves.length; i++) {
      const res: AtaRes = this.applyMove(moves[i].from, moves[i].to);
      let v: number = 0;
      if (this.isTerminal()) { v = this.terminalValue(); } else { v = this.search(depth - 1, 1, alpha, 1000000000); }
      this.undoMove(res);
      if (v > bestV) { bestV = v; best = moves[i]; }
      if (bestV > alpha) { alpha = bestV; }
    }
    return best;
  }

  // ───────── 提示（带理由） ─────────

  /** 玩家（黑）提示：win（立即终局并获胜）→ 综合价值最高的一步（jump/flip/clone）→ none */
  private chooseHint(): AtaHint {
    const moves: AtaMove[] = this.movesOf(1);
    if (moves.length === 0) { return { from: -1, to: -1, kind: 'none', flips: 0 }; }
    for (let i = 0; i < moves.length; i++) {
      const m: AtaMove = moves[i];
      const res: AtaRes = this.applyMove(m.from, m.to);
      let win: boolean = false;
      if (this.isTerminal()) {
        if (this.countOf(1) > this.countOf(2)) { win = true; }
      }
      this.undoMove(res);
      if (win) { return { from: m.from, to: m.to, kind: 'win', flips: m.flips }; }
    }
    let best: AtaMove = moves[0]; let bestV: number = -1e18;
    for (let i = 0; i < moves.length; i++) {
      const m: AtaMove = moves[i];
      const res: AtaRes = this.applyMove(m.from, m.to);
      const base: number = -this.evalBoard();
      this.undoMove(res);
      const extra: number = m.flips * 1000 + (m.kind === 'clone' ? 120 : 0);
      const v: number = base + extra;
      if (v > bestV) { bestV = v; best = m; }
    }
    let kind: string = 'clone';
    if (best.kind === 'jump') { kind = 'jump'; }
    else if (best.flips > 0) { kind = 'flip'; }
    return { from: best.from, to: best.to, kind: kind, flips: best.flips };
  }

  // ───────── 交互与流程 ─────────

  private onCell(idx: number): void {
    if (this.over || this.turn !== 0) { return; }
    this.hintTo = -1;
    if (this.board[idx] === 1) {
      Haptics.tap();
      this.selected = this.selected === idx ? -1 : idx;
      if (this.selected >= 0) { this.msg = TG2('已选 {0}：相邻空格克隆，两格空格跳跃。', this.coordName(idx)); }
      this.sync();
      return;
    }
    if (this.board[idx] !== 0) { return; }
    let from: number = -1;
    if (this.selected >= 0 && this.isLegalMove(1, this.selected, idx)) { from = this.selected; }
    if (from < 0) { from = this.bestSourceFor(idx, 1); }
    if (from < 0) { this.selected = -1; this.sync(); return; }
    this.selected = -1;
    Haptics.tap();
    this.aiSeq += 1;
    const res: AtaRes = this.applyMove(from, idx);
    this.sync();
    this.moves += 1;
    const fn: string = this.coordName(from); const tn: string = this.coordName(idx);
    if (res.flips.length > 0) {
      this.msg = TG2('你走 {0}→{1}，翻转 {2} 枚白子！', fn, tn, res.flips.length);
    } else {
      this.msg = TG2('你走 {0}→{1}。', fn, tn);
    }
    console.info('ATAXX_MOVE who=player from=' + fn + ' to=' + tn + ' kind=' + res.kind + ' flips=' + String(res.flips.length) + ' p=' + String(this.pPieces) + ' a=' + String(this.aPieces) + ' moves=' + String(this.moves));
    if (this.isTerminal()) { this.finishByCount(); return; }
    if (!this.hasMove(2)) {
      console.info('ATAXX_PASS who=ai');
      this.msg = this.msg + TG('电脑无子可走，过手。');
      this.turn = 0; this.sync();
      return;
    }
    this.turn = 1;
    this.msg = TG('电脑思考中…');
    this.sync();
    this.scheduleAi(360);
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
    const mv: AtaMove = this.pickAiMove(this.diff);
    const thinkMs: number = Date.now() - t0;
    if (mv.from < 0 || this.board[mv.from] !== 2 || this.board[mv.to] !== 0) {
      console.info('ATAXX_PASS who=ai');
      this.msg = this.msg + TG('电脑无子可走，过手。');
      this.turn = 0; this.sync();
      return;
    }
    const res: AtaRes = this.applyMove(mv.from, mv.to);
    this.sync();
    this.moves += 1;
    const fn: string = this.coordName(mv.from); const tn: string = this.coordName(mv.to);
    if (res.flips.length > 0) {
      this.msg = TG2('电脑走 {0}→{1}，翻转 {2} 枚黑子！', fn, tn, res.flips.length);
    } else {
      this.msg = TG2('电脑走 {0}→{1}。', fn, tn);
    }
    console.info('ATAXX_AI diff=' + String(this.diff) + ' from=' + fn + ' to=' + tn + ' kind=' + res.kind + ' flips=' + String(res.flips.length) + ' p=' + String(this.pPieces) + ' a=' + String(this.aPieces) + ' moves=' + String(this.moves) + ' ms=' + String(thinkMs));
    if (this.isTerminal()) { this.finishByCount(); return; }
    if (!this.hasMove(1)) {
      console.info('ATAXX_PASS who=player');
      this.msg = this.msg + TG('你无子可走，过手。');
      this.turn = 1; this.sync();
      this.scheduleAi(700);
      return;
    }
    this.turn = 0;
    this.sync();
  }

  private finishByCount(): void {
    const p: number = this.countOf(1); const a: number = this.countOf(2);
    this.finish(this.outcomeOf(p, a));
  }

  private finish(outcome: number): void {
    this.aiSeq += 1;
    this.over = true;
    this.outcome = outcome;
    this.selected = -1;
    this.hintTo = -1;
    this.sync();
    const p: number = this.countOf(1); const a: number = this.countOf(2);
    if (outcome > 0) { this.msg = TG2('终局你 {0} 子对电脑 {1} 子，你赢了！🎉', p, a); }
    else if (outcome === 0) { this.msg = TG2('终局双方各 {0} 子，和棋。', p); }
    else { this.msg = TG2('终局你 {0} 子对电脑 {1} 子，电脑赢了，再来一局？', p, a); }
    const score: number = this.scoreFor(outcome);
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    const solved: boolean = outcome > 0;
    const winner: string = outcome > 0 ? 'player' : (outcome === 0 ? 'draw' : 'ai');
    this.sync();
    console.info('ATAXX_END solved=' + String(solved) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' moves=' + String(this.moves) + ' p=' + String(p) + ' a=' + String(a) + ' winner=' + winner + ' hintsUsed=' + String(hintsUsed));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'ataxx', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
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
    const h: AtaHint = this.chooseHint();
    if (h.kind === 'none') {
      this.msg = TG('提示：当前没有合法落点，只能过手。');
      this.hintTo = -1;
    } else {
      const mv: string = this.coordName(h.from) + '→' + this.coordName(h.to);
      if (h.kind === 'win') {
        const sim: AtaRes = this.applyMove(h.from, h.to);
        const pf: number = this.countOf(1); const af: number = this.countOf(2);
        this.undoMove(sim);
        this.msg = TG2('提示：{0} 可立即锁定胜局——终局你将以 {1} 颗黑子对 {2} 颗白子获胜！', mv, pf, af);
      } else if (h.kind === 'flip') {
        this.msg = TG2('提示：{0} 落在白子旁，翻转 {1} 枚白子——落点 8 格内的敌子全部变色。', mv, h.flips);
      } else if (h.kind === 'clone') {
        const sim: AtaRes = this.applyMove(h.from, h.to);
        const pf: number = this.countOf(1);
        this.undoMove(sim);
        this.msg = TG2('提示：{0} 克隆到相邻空格：原位保留、落点新生，黑子增至 {1} 枚并扩大控制。', mv, pf);
      } else {
        this.msg = TG2('提示：{0} 跳跃两格抢占要点，并翻转 {1} 枚白子；原位腾空，落点四周归你。', mv, h.flips);
      }
      this.hintTo = h.to;
    }
    this.selected = -1;
    this.sync();
    const fs: string = h.from >= 0 ? this.coordName(h.from) : '-';
    const ts: string = h.to >= 0 ? this.coordName(h.to) : '-';
    console.info('ATAXX_HINT kind=' + h.kind + ' from=' + fs + ' to=' + ts + ' flips=' + String(h.flips) + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 自测 ─────────

  private clearAta(): void {
    this.board = [];
    for (let i = 0; i < 49; i++) { this.board.push(0); }
  }

  private putAta(color: number, coords: string[]): void {
    for (let i = 0; i < coords.length; i++) {
      const idx: number = this.parseCoord(coords[i]);
      if (idx >= 0) { this.board[idx] = color; }
    }
  }

  private setInitialAta(): void {
    this.clearAta();
    this.board[0] = 2; this.board[48] = 2;
    this.board[6] = 1; this.board[42] = 1;
  }

  private sameAs(snap: number[]): boolean {
    if (snap.length !== this.board.length) { return false; }
    for (let i = 0; i < snap.length; i++) { if (snap[i] !== this.board[i]) { return false; } }
    return true;
  }

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // t1 参数/坐标/初始摆法与 16 步
    const p1: boolean = this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1
      && this.scoreFor(1) === 100 && this.scoreFor(0) === 40 && this.scoreFor(-1) === 20
      && this.outcomeOf(3, 2) === 1 && this.outcomeOf(2, 2) === 0 && this.outcomeOf(1, 2) === -1
      && this.coordName(0) === 'A1' && this.coordName(6) === 'G1' && this.coordName(42) === 'A7'
      && this.coordName(48) === 'G7' && this.coordName(24) === 'D4'
      && this.parseCoord('A1') === 0 && this.parseCoord('G7') === 48 && this.parseCoord('D4') === 24;
    this.setInitialAta();
    const s1: boolean = this.board[0] === 2 && this.board[48] === 2 && this.board[6] === 1 && this.board[42] === 1
      && this.countOf(1) === 2 && this.countOf(2) === 2 && this.movesOf(1).length === 16 && this.movesOf(2).length === 16
      && this.hasMove(1) && this.hasMove(2) && !this.isTerminal();
    const t1: boolean = p1 && s1;
    // t2 克隆：原位保留、落点新生、只翻落点邻敌
    this.clearAta(); this.putAta(1, ['C4']); this.putAta(2, ['B4', 'C3']);
    const before2: number[] = this.board.slice();
    const r2: AtaRes = this.applyMove(this.parseCoord('C4'), this.parseCoord('D4'));
    const c1: boolean = r2.kind === 'clone' && this.board[this.parseCoord('C4')] === 1 && this.board[this.parseCoord('D4')] === 1
      && this.board[this.parseCoord('C3')] === 1 && this.board[this.parseCoord('B4')] === 2
      && r2.flips.length === 1 && this.countOf(1) === 3 && this.countOf(2) === 1;
    this.undoMove(r2);
    const t2: boolean = c1 && this.sameAs(before2) && this.countOf(1) === 1 && this.countOf(2) === 2;
    // t3 跳跃：原位腾空、落点翻转
    this.clearAta(); this.putAta(1, ['E5']); this.putAta(2, ['D4', 'F5']);
    const before3: number[] = this.board.slice();
    const r3: AtaRes = this.applyMove(this.parseCoord('E5'), this.parseCoord('C3'));
    const c3: boolean = r3.kind === 'jump' && this.board[this.parseCoord('E5')] === 0 && this.board[this.parseCoord('C3')] === 1
      && this.board[this.parseCoord('D4')] === 1 && this.board[this.parseCoord('F5')] === 2
      && r3.flips.length === 1 && this.countOf(1) === 2 && this.countOf(2) === 1;
    this.undoMove(r3);
    const t3: boolean = c3 && this.sameAs(before3);
    // t4 8 方向全翻 + 合法步距离/占位检查
    this.clearAta(); this.putAta(1, ['C3']); this.putAta(2, ['D4', 'E4', 'F4', 'D5', 'F5', 'D6', 'E6', 'F6']);
    const r4: AtaRes = this.applyMove(this.parseCoord('C3'), this.parseCoord('E5'));
    const f8: boolean = r4.kind === 'jump' && r4.flips.length === 8 && this.countOf(1) === 9 && this.countOf(2) === 0
      && this.board[this.parseCoord('C3')] === 0 && this.board[this.parseCoord('E5')] === 1 && this.board[this.parseCoord('D4')] === 1
      && this.board[this.parseCoord('F6')] === 1;
    this.undoMove(r4);
    this.clearAta(); this.putAta(1, ['D4']);
    const mv4: AtaMove[] = this.movesOf(1);
    let lc: boolean = true; let hasClone: boolean = false; let hasJump: boolean = false;
    for (let i = 0; i < mv4.length; i++) {
      const m: AtaMove = mv4[i];
      if (this.board[m.from] !== 1 || this.board[m.to] !== 0) { lc = false; }
      const dd: number = this.dist(m.from, m.to);
      if (dd === 1) { hasClone = true; } else if (dd === 2) { hasJump = true; } else { lc = false; }
    }
    const d4OK: boolean = mv4.length === 24 && hasClone && hasJump && this.isLegalMove(1, this.parseCoord('D4'), this.parseCoord('E4'))
      && !this.isLegalMove(1, this.parseCoord('D4'), this.parseCoord('D4')) && !this.isLegalMove(1, this.parseCoord('D4'), this.parseCoord('A4'));
    this.board[this.parseCoord('E4')] = 2;
    const occOK: boolean = this.movesOf(1).length === 23 && !this.isLegalMove(1, this.parseCoord('D4'), this.parseCoord('E4'));
    const t4: boolean = f8 && lc && d4OK && occOK;
    // t5 AI：合法/确定性/翻转偏好/终局取胜步
    this.setInitialAta();
    const e1: AtaMove = this.pickAiMove(0); const e2: AtaMove = this.pickAiMove(0);
    const n1: AtaMove = this.pickAiMove(1); const n2: AtaMove = this.pickAiMove(1);
    const h1: AtaMove = this.pickAiMove(2); const h2: AtaMove = this.pickAiMove(2);
    const legal3: boolean = this.isLegalMove(2, e1.from, e1.to) && this.isLegalMove(2, n1.from, n1.to) && this.isLegalMove(2, h1.from, h1.to)
      && this.countOf(1) === 2 && this.countOf(2) === 2 && this.board[0] === 2 && this.board[48] === 2;
    const det: boolean = e1.from === e2.from && e1.to === e2.to && n1.from === n2.from && n1.to === n2.to && h1.from === h2.from && h1.to === h2.to;
    let flipPref: boolean = true;
    for (let d = 0; d <= 2; d++) {
      this.clearAta(); this.putAta(2, ['A1', 'G7']); this.putAta(1, ['B2']);
      const fm: AtaMove = this.pickAiMove(d);
      if (fm.from < 0 || this.board[fm.from] !== 2 || this.board[fm.to] !== 0) { flipPref = false; continue; }
      const fr: AtaRes = this.applyMove(fm.from, fm.to);
      if (fr.flips.length < 1) { flipPref = false; }
      this.undoMove(fr);
    }
    let winPick: boolean = true;
    for (let d = 0; d <= 2; d++) {
      this.clearAta();
      for (let i = 0; i < 49; i++) { if (i !== 24) { this.board[i] = (i % 2 === 1) ? 1 : 2; } }
      const wm: AtaMove = this.pickAiMove(d);
      if (wm.to !== 24) { winPick = false; continue; }
      const wr: AtaRes = this.applyMove(wm.from, wm.to);
      if (!this.isTerminal() || this.countOf(2) <= this.countOf(1)) { winPick = false; }
      this.undoMove(wr);
    }
    const t5: boolean = legal3 && det && flipPref && winPick;
    // t6 提示五类：
    // win：奇数格黑、偶数格白、仅 24 空；黑填 24 后终局并领先
    this.clearAta();
    for (let i = 0; i < 49; i++) { if (i !== 24) { this.board[i] = (i % 2 === 1) ? 2 : 1; } }
    const hWin: AtaHint = this.chooseHint();
    const winOK: boolean = hWin.kind === 'win' && hWin.to === 24 && this.isLegalMove(1, hWin.from, hWin.to);
    // flip：克隆 B2 旁的落点
    this.clearAta(); this.putAta(1, ['A1']); this.putAta(2, ['B2']);
    const hFlip: AtaHint = this.chooseHint();
    const flipOK: boolean = hFlip.kind === 'flip' && hFlip.flips >= 1 && this.isLegalMove(1, hFlip.from, hFlip.to);
    // clone：初始局面，无翻转，最佳为克隆
    this.setInitialAta();
    const hClone: AtaHint = this.chooseHint();
    const cloneOK: boolean = hClone.kind === 'clone' && hClone.flips === 0 && this.isLegalMove(1, hClone.from, hClone.to);
    // jump：C3 落到三白包围处一翻三，优于只翻二的克隆
    this.clearAta(); this.putAta(1, ['A1']); this.putAta(2, ['B2', 'C2', 'B3']);
    const hJump: AtaHint = this.chooseHint();
    const jumpOK: boolean = hJump.kind === 'jump' && hJump.to === this.parseCoord('C3') && hJump.flips === 3 && this.isLegalMove(1, hJump.from, hJump.to);
    // none：满盘
    this.clearAta();
    for (let i = 0; i < 49; i++) { this.board[i] = (i % 2 === 0) ? 1 : 2; }
    const hNone: AtaHint = this.chooseHint();
    const noneOK: boolean = hNone.kind === 'none' && hNone.from === -1;
    const t6: boolean = winOK && flipOK && cloneOK && jumpOK && noneOK;
    // t7 过手与终局判据
    this.clearAta();
    for (let r = 0; r < 7; r++) {
      for (let c = 0; c < 7; c++) {
        const idx: number = r * 7 + c;
        if (idx === 48) { continue; }
        if (r <= 3 || c <= 3) { this.board[idx] = 1; } else { this.board[idx] = 2; }
      }
    }
    const passOK: boolean = !this.boardFull() && !this.hasMove(1) && this.hasMove(2) && this.movesOf(1).length === 0
      && this.movesOf(2).length > 0 && !this.isTerminal() && this.countOf(1) === 40 && this.countOf(2) === 8;
    this.board[48] = 1;
    const fullOK: boolean = this.boardFull() && !this.hasMove(1) && !this.hasMove(2) && this.isTerminal()
      && this.movesOf(1).length === 0 && this.movesOf(2).length === 0 && this.countOf(1) === 41 && this.countOf(2) === 8
      && this.outcomeOf(41, 8) === 1 && this.outcomeOf(20, 20) === 0 && this.outcomeOf(8, 41) === -1;
    const t7: boolean = passOK && fullOK;
    // t8 应用/撤销多步复原 + 计数一致 + 初始 AI 无步返回值
    this.clearAta(); this.putAta(1, ['A1', 'B1']); this.putAta(2, ['G7', 'F7']);
    const snap8: number[] = this.board.slice();
    const rA: AtaRes = this.applyMove(this.parseCoord('A1'), this.parseCoord('A2'));
    const rB: AtaRes = this.applyMove(this.parseCoord('G7'), this.parseCoord('G5'));
    const rC: AtaRes = this.applyMove(this.parseCoord('B1'), this.parseCoord('B3'));
    const midOK: boolean = rA.kind === 'clone' && rB.kind === 'jump' && rC.kind === 'jump'
      && this.board[this.parseCoord('A1')] === 1 && this.board[this.parseCoord('A2')] === 1
      && this.board[this.parseCoord('G7')] === 0 && this.board[this.parseCoord('G5')] === 2
      && this.board[this.parseCoord('B1')] === 0 && this.board[this.parseCoord('B3')] === 1
      && this.countOf(1) === 3 && this.countOf(2) === 2;
    this.undoMove(rC); this.undoMove(rB); this.undoMove(rA);
    const restored8: boolean = this.sameAs(snap8) && this.countOf(1) === 2 && this.countOf(2) === 2;
    this.clearAta();
    const noneAI: AtaMove = this.pickAiMove(1);
    const noneAI2: AtaMove = this.pickAiMove(0);
    let rc8: boolean = true;
    for (let i = 0; i < 49; i++) { if (this.parseCoord(this.coordName(i)) !== i) { rc8 = false; } }
    const t8: boolean = midOK && restored8 && noneAI.from === -1 && noneAI.to === -1 && noneAI2.from === -1 && rc8;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('ATAXXTEST self=' + (all ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - t0));
  }

  // ───────── 界面 ─────────

  private glyphAt(i: number): string {
    return i < this.cells.length ? this.cells[i] : '·';
  }

  private rowKey(r: number): string {
    let s: string = '';
    for (let c = 0; c < 7; c++) { s += this.glyphAt(r * 7 + c); }
    const sel: number = (this.selected >= 0 && Math.floor(this.selected / 7) === r) ? (this.selected % 7) + 1 : 0;
    const hnt: number = (this.hintTo >= 0 && Math.floor(this.hintTo / 7) === r) ? (this.hintTo % 7) + 1 : 0;
    return s + '|' + String(sel) + '|' + String(hnt);
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC753：语言文化背景推广批次3——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC747：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC728：豆包CLI原生原创水粉插画《小章鱼的彩球绒球》。只在已读紧凑态置于操作区下方作无字纯装饰；不参与规则/判定/点击，展开长规则时隐藏。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.ataxx_octopus_color_balls_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: Space.xs }) {
      Row({ space: Space.sm }) {
        Text(TG('吸格棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).maxLines(1)
        Text(TG('克隆或跳跃，子多者胜')).fontSize(FontSize.sm).fontColor(Palette.violet).textAlign(TextAlign.End).layoutWeight(1).maxLines(2)
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Text(TG2('你 黑 · {0} 子', this.pPieces)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 6, bottom: 6 }).backgroundColor(this.theme.surfaceAlt).borderRadius(12)
        Text(TG2('电脑 白 · {0} 子', this.aPieces)).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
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

      Column({ space: 1 }) {
        ForEach(this.rows, (r: number) => {
          Row({ space: 1 }) {
            ForEach(this.cols, (c: number) => {
              Stack({ alignContent: Alignment.Center }) {
                if (this.glyphAt(r * 7 + c) === '●') {
                  Circle({ width: 28, height: 28 }).fill('#0F172A').stroke('#94A3B8').strokeWidth(1.5)
                  Text('●').fontSize(15).fontColor('#0F172A').width(34).height(34).textAlign(TextAlign.Center).lineHeight(34)
                } else if (this.glyphAt(r * 7 + c) === '○') {
                  Circle({ width: 28, height: 28 }).fill('#F8FAFC').stroke('#334155').strokeWidth(1.5)
                  Text('○').fontSize(15).fontColor('#F8FAFC').width(34).height(34).textAlign(TextAlign.Center).lineHeight(34)
                } else {
                  Text('·').fontSize(16).fontWeight(FontWeight.Bold).fontColor(this.theme.inkSoft).width(34).height(34).textAlign(TextAlign.Center).lineHeight(34)
                }
              }
              .width(36).height(36).backgroundColor(this.theme.surface).borderRadius(6)
              .borderWidth((this.selected === r * 7 + c || this.hintTo === r * 7 + c) ? 2 : 0)
              .borderColor(Palette.violet)
              .onClick(() => { this.onCell(r * 7 + c); })
            }, (c: number) => String(c) + ':' + this.glyphAt(r * 7 + c) + ':' + String(this.selected === r * 7 + c) + ':' + String(this.hintTo === r * 7 + c))
          }
        }, (r: number) => String(r) + ':' + this.rowKey(r))
      }
      .backgroundColor(this.theme.surfaceAlt).borderRadius(14).padding(5)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(9)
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
        Text(TG('规则：7×7，黑子占右上与左下角、白子占左上与右下角，你执黑先下。每步克隆（到相邻空格，原位保留）或跳跃（到两格空格，原位腾空），落点 8 邻域内的白子全部翻成黑子。满盘或双方无子可走时结束，子多者胜、相等和棋；无步可走者过手。电脑：简单 1 层、普通 2 层、困难 3 层 α-β，只读公开棋盘。胜 100、和 40、负 20 分。'))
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
