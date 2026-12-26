/**
 * 吞噬井字棋 / Gobblet Gobblers（#433；BOARD）
 *
 * 规则：3×3 棋盘（A1–C3，idx=r*3+c）。双方各有 6 枚棋子：大(3)、中(2)、小(1)各 2 枚，开局全在手中。
 *   玩家执红=1 先手；电脑执蓝=2，AI 用 10+size 表示（11 小 / 12 中 / 13 大）。
 *   每回合二选一：① 从手牌放一枚己方棋子到空格，或盖住任意比它更小的棋子（可盖对手或自己的）；② 移动盘面上己方可见顶子到另一格（空格或更小的顶子）；移走后露出下面被盖的棋子。
 *   落点顶子尺寸必须小于当前子（同尺寸/更大的不能盖）；不能不动或移到同一格。
 *   胜负：行动后若行动方有 3 枚己方顶子横/竖/斜连线 → 行动方胜；若行动方未连线但对方因翻开而三连 → 对方胜；若双方同时三连 → 行动方胜（本作规则）。
 *   和棋：同一局面（棋盘叠子+双方手牌+轮到谁走）第三次出现（三次重复，本作规则）；或当前方无合法步。
 *   计分：玩家胜 100、和 40、负 20；solved=玩家胜。
 * 难度（GameDiff.of('gobblet')）：简单/提示3（1 层直观评估）；普通/提示2（2 层 α-β）；困难/提示1（3 层 α-β）。
 *   AI 只读公开棋盘与手牌、确定性、不作弊。
 * 提示：win（立即三连）→ block（消除对手下一步立即三连威胁）→ cover/move/place（按局面评估+覆盖/移动加权选最优）→ none。
 * 日志：GOBBLET_START diff hints p=6 a=6 moves=0；GOBBLET_MOVE who=player kind=place|cover|move|movecover from=hand|A1 to=B2 size=1 p=.. a=.. moves=..；
 *   GOBBLET_AI diff=.. kind=.. from=.. to=.. size=.. p=.. a=.. moves=.. ms=..；GOBBLET_HINT kind=.. from=.. to=.. hintsLeft=..；
 *   GOBBLET_END solved score diff moves p a winner=player|ai|draw hintsUsed reason=line|threefold|nomove；p/a 为双方场上可见顶子数。
 * 自测：GOBBLETTEST t1..t8（常量/坐标/初始 27 步；手牌放置/盖子/尺寸合法性；移动顶子翻开与盖己子；被压子不可动/同格/等大限制；AI 三档合法确定/必胜/必堵；提示六类 win/block/cover/move/place/none；胜负规则含同时三连与三次重复和棋；多步应用撤销复原/无步 AI 返回/重置）。
 * 联机（LAN 54）：LanLobby 白名单 gobblet；房主=红(1)先手、加入方=蓝(2)；动作协议 'm<from>,<size>,<to>'（from=-1 手牌；size 1..3；to 0..8），双方用同一 applyMove 确定性演化；支持观战回放（LanMatch.applySync 顺序回调）、暂停冻结、投票重开（局内重开按钮发 sendRestartReq）、快捷喊话（GameHost 浮层）、复盘历史（LanMatch.history）；提示按本地颜色计算；runLanTest 双角色协议自测 GOBBLETLANTEST；日志 GOBBLET_MOVE who=local color=.. / GOBBLET_LAN_REMOTE color=.. / GOBBLET_LAN_REJECT reason=.. / GOBBLET_END ... lan=1。
 */

import { FontSize, Space, Palette, Theme } from '../core/Design';
import { Haptics } from '../core/Haptics';
import { TG, TG2 } from '../core/GameI18n';
import { LangCultureBg } from '../core/LangCultureBg';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { ProgressStore } from '../core/ProgressStore';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

interface GobMove {
  from: number;
  size: number;
  to: number;
  cover: boolean;
}

interface GobRes {
  color: number;
  from: number;
  size: number;
  to: number;
  covered: number;
}

interface GobHint {
  from: number;
  size: number;
  to: number;
  kind: string;
}

const GOB_RED: string = '#E5484D';
const GOB_RED_DEEP: string = '#7F1D1D';
const GOB_BLUE: string = '#3E63DD';
const GOB_BLUE_DEEP: string = '#1E3A8A';

@Component
export struct GPGobblet {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private pHand: number[] = [2, 2, 2];
  @State private aHand: number[] = [2, 2, 2];
  @State private cellA: number[] = [];
  @State private cellB: number[] = [];
  @State private cellC: number[] = [];
  @State private pTops: number = 0;
  @State private aTops: number = 0;
  @State private turn: number = 0;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private selKind: number = 0;
  @State private selSize: number = 0;
  @State private selCell: number = -1;
  @State private hintFrom: number = -1;
  @State private hintTo: number = -1;
  @State private hintsMax: number = 2;
  @State private hintsLeft: number = 2;
  /** RC719：仅展示状态；首次未读自动展开规则并立即持久记已读，下次默认紧凑，可随时用“怎么玩”重开。不参与AI/计分/日志/存档玩法。 */
  @State private showHelp: boolean = false;
  @State private moves: number = 0;

  private stacks: number[][] = [];
  private resP: number[] = [2, 2, 2];
  private resA: number[] = [2, 2, 2];
  private history: string[] = [];
  private diff: number = 1;
  private startedAt: number = 0;
  private testing: boolean = false;
  private aiSeq: number = 0;
  private outcome: number = 0;
  private remoteApplying: boolean = false;

  private handSlots: number[] = [3, 3, 2, 2, 1, 1];
  private cells: number[] = [0, 1, 2, 3, 4, 5, 6, 7, 8];
  private rows: number[] = [0, 1, 2];
  private cols: number[] = [0, 1, 2];
  private lines: number[][] = [[0, 1, 2], [3, 4, 5], [6, 7, 8], [0, 3, 6], [1, 4, 7], [2, 5, 8], [0, 4, 8], [2, 4, 6]];

  aboutToAppear(): void {
    console.info('LANGBG game=gobblet lang=' + LangCultureBg.tag() + ' art=' + LangCultureBg.tag());
    LanRace.noteStart();
    const introSeen: boolean = ProgressStore.introSeen('gobblet');
    this.showHelp = !introSeen;
    ProgressStore.markIntroSeen('gobblet');
    console.info('RULESINTRO game=gobblet plays=' + String(ProgressStore.playsOf('gobblet')) + ' introSeen=' + String(introSeen) + ' showHelp=' + String(this.showHelp));
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    if (!LanMatch.isActive()) { this.runLanTest(); }
    if (!LanMatch.isActive()) { setTimeout(() => { this.runSelfTest(); }, 80); }
  }

  onRestart(): void { this.reset(); }

  // ───────── 常量 / 坐标 / 颜色/尺寸 ─────────

  private hintsOf(diff: number): number { return diff <= 0 ? 3 : (diff === 1 ? 2 : 1); }

  private scoreFor(outcome: number): number { return outcome > 0 ? 100 : (outcome === 0 ? 40 : 20); }

  private coordName(idx: number): string {
    const r: number = Math.floor(idx / 3);
    const c: number = idx % 3;
    return String.fromCharCode(65 + c) + String(r + 1);
  }

  private parseCoord(s: string): number {
    if (s.length < 2) { return -1; }
    const c: number = s.charCodeAt(0) - 65;
    const r: number = Number(s.substring(1)) - 1;
    if (c < 0 || c > 2 || r < 0 || r > 2) { return -1; }
    return r * 3 + c;
  }

  private colorOf(code: number): number { return code === 0 ? 0 : (code >= 10 ? 2 : 1); }

  private sizeOf(code: number): number { return code % 10; }

  private handOf(color: number): number[] { return color === 1 ? this.resP : this.resA; }

  /** 本地玩家颜色：单机=红(1)；联机房主=红(1)、加入方=蓝(2) */
  private myColor(): number {
    if (!LanMatch.isActive()) { return 1; }
    return LanMatch.mySide() === Side.GUEST ? 2 : 1;
  }

  /** 胜者颜色 → 本地视角结果（+1 本地胜 / 0 和 / -1 本地负） */
  private outcomeForWinner(w: number): number {
    if (w === 0) { return 0; }
    return w === this.myColor() ? 1 : -1;
  }

  /** 本地是否可操作：单机看 turn===0；联机还要求 myTurn（观战/暂停恒 false）且轮到本地颜色 */
  private canAct(): boolean {
    if (this.over || this.testing) { return false; }
    if (LanMatch.isActive()) {
      if (LanMatch.isPaused() || !LanMatch.myTurn()) { return false; }
      return this.turn === this.myColor() - 1;
    }
    return this.turn === 0;
  }

  private topColorAt(idx: number): number {
    const st: number[] = this.stacks[idx];
    if (st.length === 0) { return 0; }
    return this.colorOf(st[st.length - 1]);
  }

  private topCodeAt(idx: number): number {
    const st: number[] = this.stacks[idx];
    if (st.length === 0) { return 0; }
    return st[st.length - 1];
  }

  // ───────── 同步 UI / 重置 ─────────

  private sync(): void {
    const a: number[] = [];
    const b: number[] = [];
    const c: number[] = [];
    let pt: number = 0;
    let at: number = 0;
    for (let i = 0; i < 9; i++) {
      const st: number[] = this.stacks[i];
      const n: number = st.length;
      if (n > 0) {
        a.push(st[n - 1]);
        if (this.colorOf(st[n - 1]) === 1) { pt += 1; } else { at += 1; }
      } else {
        a.push(0);
      }
      b.push(n > 1 ? st[n - 2] : 0);
      c.push(n > 2 ? st[n - 3] : 0);
    }
    this.cellA = a;
    this.cellB = b;
    this.cellC = c;
    this.pTops = pt;
    this.aTops = at;
    this.pHand = [this.resP[0], this.resP[1], this.resP[2]];
    this.aHand = [this.resA[0], this.resA[1], this.resA[2]];
  }

  private clearGob(): void {
    this.stacks = [];
    for (let i = 0; i < 9; i++) { this.stacks.push([]); }
    this.resP = [2, 2, 2];
    this.resA = [2, 2, 2];
    this.history = [];
  }

  private reset(): void {
    this.aiSeq += 1;
    this.diff = GameDiff.of('gobblet');
    this.hintsMax = this.hintsOf(this.diff);
    this.hintsLeft = this.hintsMax;
    this.turn = 0;
    this.over = false;
    this.moves = 0;
    this.outcome = 0;
    this.selKind = 0;
    this.selSize = 0;
    this.selCell = -1;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.clearGob();
    this.history.push(this.posKey(1));
    if (LanMatch.isActive()) {
      this.msg = TG('联机对局：红方先手、蓝方后手。');
    } else {
      this.msg = TG('3×3 叠吞井字棋：双方各有大、中、小棋子 2 枚。轮到你时，可从手牌放一枚到空格或盖住更小的子，或移动盘面上己方的顶子（移走会露出下面的棋子）；先让 3 枚己方顶子连成一线者胜，三次重复局面则和棋。');
    }
    this.startedAt = Date.now();
    this.sync();
    console.info('GOBBLET_START diff=' + String(this.diff) + ' hints=' + String(this.hintsMax) + ' p=6 a=6 moves=0 lan=' + (LanMatch.isActive() ? '1' : '0'));
  }

  // ───────── 规则：合法步 / 应用 / 撤销 / 连线 / 重复 ─────────

  private moveLegal(color: number, from: number, size: number, to: number): boolean {
    if (to < 0 || to > 8 || size < 1 || size > 3) { return false; }
    if (from === -1) {
      if (this.handOf(color)[size - 1] <= 0) { return false; }
    } else {
      if (from < 0 || from > 8 || from === to) { return false; }
      const st: number[] = this.stacks[from];
      if (st.length === 0) { return false; }
      const top: number = st[st.length - 1];
      if (this.colorOf(top) !== color || this.sizeOf(top) !== size) { return false; }
    }
    const ds: number[] = this.stacks[to];
    if (ds.length > 0 && this.sizeOf(ds[ds.length - 1]) >= size) { return false; }
    return true;
  }

  private movesOf(color: number): GobMove[] {
    const out: GobMove[] = [];
    const hand: number[] = this.handOf(color);
    for (let s = 1; s <= 3; s++) {
      if (hand[s - 1] <= 0) { continue; }
      for (let t = 0; t < 9; t++) {
        const n: number = this.stacks[t].length;
        if (n === 0) {
          out.push({ from: -1, size: s, to: t, cover: false });
        } else if (this.sizeOf(this.stacks[t][n - 1]) < s) {
          out.push({ from: -1, size: s, to: t, cover: true });
        }
      }
    }
    for (let f = 0; f < 9; f++) {
      const st: number[] = this.stacks[f];
      if (st.length === 0) { continue; }
      const top: number = st[st.length - 1];
      if (this.colorOf(top) !== color) { continue; }
      const s: number = this.sizeOf(top);
      for (let t = 0; t < 9; t++) {
        if (t === f) { continue; }
        const ds: number[] = this.stacks[t];
        if (ds.length === 0) {
          out.push({ from: f, size: s, to: t, cover: false });
        } else if (this.sizeOf(ds[ds.length - 1]) < s) {
          out.push({ from: f, size: s, to: t, cover: true });
        }
      }
    }
    return out;
  }

  private applyMove(color: number, m: GobMove): GobRes {
    const code: number = color === 1 ? m.size : 10 + m.size;
    let covered: number = 0;
    if (this.stacks[m.to].length > 0) { covered = this.stacks[m.to][this.stacks[m.to].length - 1]; }
    if (m.from === -1) {
      const hand: number[] = this.handOf(color);
      hand[m.size - 1] -= 1;
    } else {
      this.stacks[m.from].pop();
    }
    this.stacks[m.to].push(code);
    return { color: color, from: m.from, size: m.size, to: m.to, covered: covered };
  }

  private undoMove(res: GobRes): void {
    this.stacks[res.to].pop();
    if (res.from === -1) {
      const hand: number[] = this.handOf(res.color);
      hand[res.size - 1] += 1;
    } else {
      this.stacks[res.from].push(res.color === 1 ? res.size : 10 + res.size);
    }
  }

  private hasLine(color: number): boolean {
    for (let i = 0; i < 8; i++) {
      const L: number[] = this.lines[i];
      if (this.topColorAt(L[0]) === color && this.topColorAt(L[1]) === color && this.topColorAt(L[2]) === color) { return true; }
    }
    return false;
  }

  /** 行动后的胜者：行动方优先（双方同时三连判行动方胜）；仅对方连线则对方胜；0=无人连线 */
  private winnerIfMoved(mover: number): number {
    if (this.hasLine(mover)) { return mover; }
    const opp: number = mover === 1 ? 2 : 1;
    if (this.hasLine(opp)) { return opp; }
    return 0;
  }

  private canWinNow(color: number): boolean {
    const moves: GobMove[] = this.movesOf(color);
    for (let i = 0; i < moves.length; i++) {
      const res: GobRes = this.applyMove(color, moves[i]);
      const w: boolean = this.hasLine(color);
      this.undoMove(res);
      if (w) { return true; }
    }
    return false;
  }

  private posKey(nextColor: number): string {
    let s: string = '';
    for (let i = 0; i < 9; i++) { s += this.stacks[i].join(',') + '/'; }
    return s + '|' + this.resP.join(',') + '|' + this.resA.join(',') + '|' + String(nextColor);
  }

  /** 记录走完一步后的局面（含下一手方），返回该局面的出现次数 */
  private notePos(nextColor: number): number {
    const k: string = this.posKey(nextColor);
    this.history.push(k);
    let n: number = 0;
    for (let i = 0; i < this.history.length; i++) { if (this.history[i] === k) { n += 1; } }
    return n;
  }

  private threefold(): boolean {
    if (this.history.length === 0) { return false; }
    const k: string = this.history[this.history.length - 1];
    let n: number = 0;
    for (let i = 0; i < this.history.length; i++) { if (this.history[i] === k) { n += 1; } }
    return n >= 3;
  }

  private kindOf(m: GobMove): string {
    if (m.from === -1) { return m.cover ? 'cover' : 'place'; }
    return m.cover ? 'movecover' : 'move';
  }

  private fromName(m: GobMove): string { return m.from === -1 ? 'hand' : this.coordName(m.from); }

  // ───────── 评估与搜索（AI=2 蓝方视角） ─────────

  private evalBoard(): number {
    let score: number = 0;
    const tops: number[] = [];
    const sz: number[] = [];
    for (let i = 0; i < 9; i++) {
      const code: number = this.topCodeAt(i);
      const tc: number = this.colorOf(code);
      const ts: number = code === 0 ? 0 : this.sizeOf(code);
      tops.push(tc);
      sz.push(ts);
      if (tc === 2) { score += 12 + ts * 4; } else if (tc === 1) { score -= 12 + ts * 4; }
      if (tc !== 0) {
        const posBonus: number = i === 4 ? 6 : ((i === 0 || i === 2 || i === 6 || i === 8) ? 3 : 0);
        if (tc === 2) { score += posBonus; } else { score -= posBonus; }
      }
    }
    for (let li = 0; li < 8; li++) {
      const L: number[] = this.lines[li];
      let c2: number = 0;
      let c1: number = 0;
      for (let j = 0; j < 3; j++) {
        if (tops[L[j]] === 2) { c2 += 1; } else if (tops[L[j]] === 1) { c1 += 1; }
      }
      if (c1 === 0 && c2 > 0) { score += c2 === 2 ? 48 : 5; }
      if (c2 === 0 && c1 > 0) { score -= c1 === 2 ? 48 : 5; }
    }
    for (let s = 0; s < 3; s++) {
      const w: number = s === 0 ? 4 : (s === 1 ? 9 : 17);
      score += (this.resA[s] - this.resP[s]) * w;
    }
    return score;
  }

  /** 走法排序：立即取胜最高；之后按己方视角评估 + 覆盖/移动加权；稳定确定性 */
  private orderMoves(color: number, limit: number): GobMove[] {
    const all: GobMove[] = this.movesOf(color);
    const n: number = all.length;
    const out: GobMove[] = [];
    if (n === 0 || limit <= 0) { return out; }
    const opp: number = color === 1 ? 2 : 1;
    const scores: number[] = [];
    for (let i = 0; i < n; i++) {
      const m: GobMove = all[i];
      const res: GobRes = this.applyMove(color, m);
      let sc: number = 0;
      if (this.hasLine(color)) {
        sc = 5000000 + m.size * 100;
      } else if (this.hasLine(opp)) {
        sc = -6000000;
      } else {
        const ev: number = this.evalBoard();
        sc = color === 2 ? ev : -ev;
        sc += (m.from === -1 ? 0 : 18) + (m.cover ? 32 : 0);
      }
      this.undoMove(res);
      scores.push(sc);
    }
    const used: boolean[] = [];
    for (let i = 0; i < n; i++) { used.push(false); }
    const take: number = Math.min(limit, n);
    for (let k = 0; k < take; k++) {
      let bi: number = -1;
      let bs: number = -1e18;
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
    const opp: number = side === 1 ? 2 : 1;
    const cap: number = depth >= 2 ? 9 : 12;
    const moves: GobMove[] = this.orderMoves(side, cap);
    if (moves.length === 0) { return 0; }
    if (side === 2) {
      let best: number = -1e9;
      let a: number = alpha;
      for (let i = 0; i < moves.length; i++) {
        const res: GobRes = this.applyMove(2, moves[i]);
        let v: number = 0;
        if (this.hasLine(2)) { v = 900000; }
        else if (this.hasLine(1)) { v = -900000; }
        else { v = this.search(depth - 1, 1, a, beta); }
        this.undoMove(res);
        if (v > best) { best = v; }
        if (best > a) { a = best; }
        if (a >= beta) { break; }
      }
      return best;
    }
    let worst: number = 1e9;
    let b: number = beta;
    for (let i = 0; i < moves.length; i++) {
      const res: GobRes = this.applyMove(1, moves[i]);
      let v: number = 0;
      if (this.hasLine(1)) { v = -900000; }
      else if (this.hasLine(2)) { v = 900000; }
      else { v = this.search(depth - 1, 2, alpha, b); }
      this.undoMove(res);
      if (v < worst) { worst = v; }
      if (worst < b) { b = worst; }
      if (alpha >= b) { break; }
    }
    return worst;
  }

  private noneMove(): GobMove { return { from: -1, size: 0, to: -1, cover: false }; }

  private pickEasy(): GobMove {
    const moves: GobMove[] = this.movesOf(2);
    if (moves.length === 0) { return this.noneMove(); }
    let best: GobMove = moves[0];
    let bestV: number = -1e18;
    for (let i = 0; i < moves.length; i++) {
      const res: GobRes = this.applyMove(2, moves[i]);
      let v: number = 0;
      if (this.hasLine(2)) { v = 900000; }
      else if (this.hasLine(1)) { v = -900000; }
      else { v = this.evalBoard(); }
      this.undoMove(res);
      if (v > bestV) { bestV = v; best = moves[i]; }
    }
    return best;
  }

  /** AI（蓝=2）选步：easy=1 层；normal=2 层 α-β；hard=3 层 α-β；确定性 */
  private pickAiMove(diff: number): GobMove {
    if (diff <= 0) { return this.pickEasy(); }
    const depth: number = diff === 1 ? 2 : 3;
    const moves: GobMove[] = this.orderMoves(2, 14);
    if (moves.length === 0) { return this.noneMove(); }
    let best: GobMove = moves[0];
    let bestV: number = -1e18;
    let alpha: number = -1000000000;
    for (let i = 0; i < moves.length; i++) {
      const res: GobRes = this.applyMove(2, moves[i]);
      let v: number = 0;
      if (this.hasLine(2)) { v = 900000; }
      else if (this.hasLine(1)) { v = -900000; }
      else { v = this.search(depth - 1, 1, alpha, 1000000000); }
      this.undoMove(res);
      if (v > bestV) { bestV = v; best = moves[i]; }
      if (bestV > alpha) { alpha = bestV; }
    }
    return best;
  }

  // ───────── 提示 ─────────

  private chooseHint(color: number): GobHint {
    const opp: number = 3 - color;
    const moves: GobMove[] = this.movesOf(color);
    if (moves.length === 0) { return { from: -1, size: 0, to: -1, kind: 'none' }; }
    for (let i = 0; i < moves.length; i++) {
      const res: GobRes = this.applyMove(color, moves[i]);
      const win: boolean = this.hasLine(color);
      this.undoMove(res);
      if (win) { return { from: moves[i].from, size: moves[i].size, to: moves[i].to, kind: 'win' }; }
    }
    const oppThreatNow: boolean = this.canWinNow(opp);
    let best: GobMove = moves[0];
    let bestSc: number = -1e18;
    let bestBlock: boolean = false;
    for (let i = 0; i < moves.length; i++) {
      const m: GobMove = moves[i];
      const res: GobRes = this.applyMove(color, m);
      const oppLineNow: boolean = this.hasLine(opp);
      const base: number = color === 2 ? this.evalBoard() : -this.evalBoard();
      const stillThreat: boolean = oppLineNow ? true : this.canWinNow(opp);
      this.undoMove(res);
      const blocks: boolean = oppThreatNow && !stillThreat;
      let sc: number = base + (m.cover ? 34 : 0) + (m.from === -1 ? 0 : 24);
      if (stillThreat) { sc -= 20000; }
      if (blocks) { sc += 15000; }
      if (sc > bestSc) { bestSc = sc; best = m; bestBlock = blocks; }
    }
    let kind: string = 'place';
    if (bestBlock) { kind = 'block'; }
    else if (best.from === -1) { kind = best.cover ? 'cover' : 'place'; }
    else { kind = best.cover ? 'cover' : 'move'; }
    return { from: best.from, size: best.size, to: best.to, kind: kind };
  }

  // ───────── 交互与流程 ─────────

  private hasSlot(hand: number[], slot: number): boolean {
    const s: number = this.handSlots[slot];
    const cnt: number = hand[s - 1];
    const firstOfSize: boolean = slot === 0 || slot === 2 || slot === 4;
    return cnt >= (firstOfSize ? 1 : 2);
  }

  private canSelectBoard(idx: number): boolean {
    if (idx < 0 || idx > 8) { return false; }
    return this.topColorAt(idx) === this.myColor();
  }

  private onHand(slot: number): void {
    if (!this.canAct()) { return; }
    const uiHand: number[] = this.myColor() === 1 ? this.pHand : this.aHand;
    if (!this.hasSlot(uiHand, slot)) { return; }
    const s: number = this.handSlots[slot];
    this.hintFrom = -1;
    this.hintTo = -1;
    Haptics.tap();
    if (this.selKind === 1 && this.selSize === s) {
      this.selKind = 0;
      this.selSize = 0;
    } else {
      this.selKind = 1;
      this.selSize = s;
      this.selCell = -1;
      this.msg = TG('已选中棋子，点目标格放置或移动。');
    }
    this.sync();
  }

  private onCell(idx: number): void {
    if (!this.canAct()) { return; }
    if (this.selKind === 1) {
      const m: GobMove = { from: -1, size: this.selSize, to: idx, cover: false };
      if (this.moveLegal(this.myColor(), -1, this.selSize, idx)) {
        this.selKind = 0;
        this.selSize = 0;
        this.playPlayer(m);
        return;
      }
      if (this.canSelectBoard(idx)) {
        this.hintFrom = -1;
        this.hintTo = -1;
        Haptics.tap();
        this.selKind = 2;
        this.selCell = idx;
        this.selSize = 0;
        this.msg = TG('已选中棋子，点目标格放置或移动。');
        this.sync();
        return;
      }
      this.msg = TG('不能这样走：只能放到空格，或盖住更小的棋子。');
      this.sync();
      return;
    }
    if (this.selKind === 2) {
      const st: number[] = this.stacks[this.selCell];
      const sz: number = st.length > 0 ? this.sizeOf(st[st.length - 1]) : 0;
      if (idx === this.selCell) {
        this.selKind = 0;
        this.selCell = -1;
        this.sync();
        return;
      }
      if (sz > 0 && this.moveLegal(this.myColor(), this.selCell, sz, idx)) {
        const from: number = this.selCell;
        this.selKind = 0;
        this.selCell = -1;
        this.playPlayer({ from: from, size: sz, to: idx, cover: false });
        return;
      }
      if (this.canSelectBoard(idx)) {
        this.hintFrom = -1;
        this.hintTo = -1;
        Haptics.tap();
        this.selCell = idx;
        this.selSize = 0;
        this.msg = TG('已选中棋子，点目标格放置或移动。');
        this.sync();
        return;
      }
      this.msg = TG('不能这样走：只能放到空格，或盖住更小的棋子。');
      this.sync();
      return;
    }
    if (this.canSelectBoard(idx)) {
      this.hintFrom = -1;
      this.hintTo = -1;
      Haptics.tap();
      this.selKind = 2;
      this.selCell = idx;
      this.selSize = 0;
      this.msg = TG('已选中棋子，点目标格放置或移动。');
      this.sync();
    }
  }

  private playPlayer(m: GobMove): void {
    const lc: number = this.myColor();
    const oc: number = 3 - lc;
    this.aiSeq += 1;
    this.hintFrom = -1;
    this.hintTo = -1;
    const cover: boolean = this.stacks[m.to].length > 0;
    const actual: GobMove = { from: m.from, size: m.size, to: m.to, cover: cover };
    const res: GobRes = this.applyMove(lc, actual);
    const kind: string = this.kindOf(actual);
    this.sync();
    this.moves += 1;
    Haptics.tap();
    const tn: string = this.coordName(actual.to);
    if (kind === 'place') { this.msg = TG2('你落子 {0}。', tn); }
    else if (kind === 'cover') { this.msg = TG2('你落子 {0}，盖住了下面的棋子。', tn); }
    else if (kind === 'move') { this.msg = TG2('你把顶子移到 {0}。', tn); }
    else { this.msg = TG2('你把顶子移到 {0}，盖住了下面的棋子。', tn); }
    const lanOn: boolean = LanMatch.isActive();
    if (lanOn) {
      LanMatch.record('m' + String(actual.from) + ',' + String(actual.size) + ',' + String(actual.to));
      console.info('GOBBLET_MOVE who=local color=' + String(lc) + ' kind=' + kind + ' from=' + this.fromName(actual) + ' to=' + tn + ' size=' + String(actual.size) + ' p=' + String(this.pTops) + ' a=' + String(this.aTops) + ' moves=' + String(this.moves) + ' lan=1');
    } else {
      console.info('GOBBLET_MOVE who=player kind=' + kind + ' from=' + this.fromName(actual) + ' to=' + tn + ' size=' + String(actual.size) + ' p=' + String(this.pTops) + ' a=' + String(this.aTops) + ' moves=' + String(this.moves));
    }
    const w: number = this.winnerIfMoved(lc);
    if (w !== 0) { this.finish(this.outcomeForWinner(w), 'line'); return; }
    const cnt: number = this.notePos(oc);
    if (cnt >= 3) { this.finish(0, 'threefold'); return; }
    if (this.movesOf(oc).length === 0) { this.finish(0, 'nomove'); return; }
    if (lanOn) {
      this.turn = oc - 1;
      this.sync();
      return;
    }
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
    if (this.over || this.turn !== 1 || this.testing || LanMatch.isActive()) { return; }
    const t0: number = Date.now();
    let mv: GobMove = this.pickAiMove(this.diff);
    const thinkMs: number = Date.now() - t0;
    if (!this.moveLegal(2, mv.from, mv.size, mv.to)) {
      const all: GobMove[] = this.movesOf(2);
      if (all.length === 0) { this.finish(0, 'nomove'); return; }
      mv = all[0];
    }
    const cover: boolean = this.stacks[mv.to].length > 0;
    const actual: GobMove = { from: mv.from, size: mv.size, to: mv.to, cover: cover };
    const res: GobRes = this.applyMove(2, actual);
    const kind: string = this.kindOf(actual);
    this.sync();
    this.moves += 1;
    const tn: string = this.coordName(actual.to);
    if (kind === 'place') { this.msg = TG2('电脑落子 {0}。', tn); }
    else if (kind === 'cover') { this.msg = TG2('电脑落子 {0}，盖住了下面的棋子。', tn); }
    else if (kind === 'move') { this.msg = TG2('电脑把顶子移到 {0}。', tn); }
    else { this.msg = TG2('电脑把顶子移到 {0}，盖住了下面的棋子。', tn); }
    console.info('GOBBLET_AI diff=' + String(this.diff) + ' kind=' + kind + ' from=' + this.fromName(actual) + ' to=' + tn + ' size=' + String(actual.size) + ' p=' + String(this.pTops) + ' a=' + String(this.aTops) + ' moves=' + String(this.moves) + ' ms=' + String(thinkMs));
    const w: number = this.winnerIfMoved(2);
    if (w !== 0) { this.finish(w === 2 ? -1 : 1, 'line'); return; }
    const cnt: number = this.notePos(1);
    if (cnt >= 3) { this.finish(0, 'threefold'); return; }
    if (this.movesOf(1).length === 0) { this.finish(0, 'nomove'); return; }
    this.turn = 0;
    this.sync();
  }

  // ───────── 局域网联机（房主=红先手，加入方=蓝；协议 m<from>,<size>,<to>） ─────────

  /** 收到对方动作（或观战回放）：m<from>,<size>,<to>；按当前 turn 推行动方并用同一 applyMove 演化 */
  private applyRemote(d: string): void {
    if (!LanMatch.isActive() || this.over || this.testing || d.length < 4) { return; }
    if (d.charAt(0) !== 'm') { return; }
    const seg: string[] = d.substring(1).split(',');
    if (seg.length < 3) { return; }
    const from: number = Number.parseInt(seg[0], 10);
    const size: number = Number.parseInt(seg[1], 10);
    const to: number = Number.parseInt(seg[2], 10);
    if (isNaN(from) || isNaN(size) || isNaN(to)) { return; }
    const mover: number = this.turn === 0 ? 1 : 2;
    // 实时联机接收：LanMatch.receive 已把 turn 切到本地，myTurn() 为真；观战时 myTurn() 恒为假（跳过颜色校验以允许回放双方）
    const liveReceive: boolean = LanMatch.myTurn();
    if (liveReceive && mover === this.myColor()) {
      console.info('GOBBLET_LAN_REJECT reason=color mover=' + String(mover) + ' to=' + String(to));
      return;
    }
    if (!this.moveLegal(mover, from, size, to)) {
      console.info('GOBBLET_LAN_REJECT reason=illegal mover=' + String(mover) + ' from=' + String(from) + ' size=' + String(size) + ' to=' + String(to));
      return;
    }
    const next: number = 3 - mover;
    this.remoteApplying = true;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.selKind = 0;
    this.selSize = 0;
    this.selCell = -1;
    const cover: boolean = this.stacks[to].length > 0;
    const actual: GobMove = { from: from, size: size, to: to, cover: cover };
    this.applyMove(mover, actual);
    const kind: string = this.kindOf(actual);
    this.sync();
    this.moves += 1;
    const tn: string = this.coordName(to);
    if (kind === 'place') { this.msg = TG2('对手落子 {0}。', tn); }
    else if (kind === 'cover') { this.msg = TG2('对手落子 {0}，盖住了下面的棋子。', tn); }
    else if (kind === 'move') { this.msg = TG2('对手把顶子移到 {0}。', tn); }
    else { this.msg = TG2('对手把顶子移到 {0}，盖住了下面的棋子。', tn); }
    console.info('GOBBLET_LAN_REMOTE color=' + String(mover) + ' kind=' + kind + ' from=' + this.fromName(actual) + ' to=' + tn + ' size=' + String(actual.size) + ' p=' + String(this.pTops) + ' a=' + String(this.aTops) + ' moves=' + String(this.moves));
    const w: number = this.winnerIfMoved(mover);
    this.remoteApplying = false;
    if (w !== 0) { this.finish(this.outcomeForWinner(w), 'line'); return; }
    const cnt: number = this.notePos(next);
    if (cnt >= 3) { this.finish(0, 'threefold'); return; }
    if (this.movesOf(next).length === 0) { this.finish(0, 'nomove'); return; }
    this.turn = next - 1;
    this.sync();
  }

  /** 协议自测（仅在非联机进入时运行）：host 收蓝子/拒越权；guest 收红子/轮次与 canAct */
  private runLanTest(): void {
    LanMatch.begin(true, (_d: string) => {}, 'gobblet');
    this.reset();
    this.turn = 1;
    this.remoteApplying = true;
    this.applyRemote('m-1,3,4');
    this.remoteApplying = false;
    const placed: boolean = this.topCodeAt(4) === 13 && this.turn === 0 && !this.over;
    this.applyRemote('m-1,2,0');
    const rejected: boolean = this.topCodeAt(0) === 0 && this.turn === 0 && this.stacks[4].length === 1;
    LanMatch.end();
    LanMatch.begin(false, (_d: string) => {}, 'gobblet');
    this.reset();
    this.remoteApplying = true;
    this.applyRemote('m-1,3,0');
    this.remoteApplying = false;
    const guestPlaced: boolean = this.topCodeAt(0) === 3 && this.turn === 1 && !this.over;
    LanMatch.setTurn(Side.GUEST);
    const guestTurn: boolean = this.myColor() === 2 && this.canAct();
    LanMatch.end();
    this.remoteApplying = false;
    this.reset();
    const ok: boolean = placed && rejected && guestPlaced && guestTurn;
    console.info('GOBBLETLANTEST self=' + (ok ? 'PASS' : 'FAIL') + ' placed=' + String(placed) + ' rejected=' + String(rejected) + ' guestPlaced=' + String(guestPlaced) + ' guestTurn=' + String(guestTurn));
  }

  private finish(outcome: number, reason: string): void {
    this.aiSeq += 1;
    this.over = true;
    this.outcome = outcome;
    this.selKind = 0;
    this.selCell = -1;
    this.hintFrom = -1;
    this.hintTo = -1;
    this.sync();
    const p: number = this.pTops;
    const a: number = this.aTops;
    if (outcome > 0) { this.msg = TG('三子连线，你赢了！🎉'); }
    else if (outcome === 0) { this.msg = TG('三次重复局面，和棋。'); }
    else if (LanMatch.isActive()) { this.msg = TG('对手连成三子，再来一局？'); }
    else { this.msg = TG('电脑连成三子，再来一局？'); }
    const score: number = this.scoreFor(outcome);
    const lanOn: boolean = LanMatch.isActive();
    const solved: boolean = lanOn ? (outcome >= 0) : (outcome > 0);
    const winner: string = outcome > 0 ? 'player' : (outcome === 0 ? 'draw' : (lanOn ? 'opponent' : 'ai'));
    const hintsUsed: number = this.hintsMax - this.hintsLeft;
    console.info('GOBBLET_END solved=' + String(solved) + ' score=' + String(score) + ' diff=' + String(this.diff) + ' moves=' + String(this.moves) + ' p=' + String(p) + ' a=' + String(a) + ' winner=' + winner + ' hintsUsed=' + String(hintsUsed) + ' reason=' + reason + (lanOn ? ' lan=1' : ''));
    if (this.testing) { return; }
    LanRace.noteDone();
    const res: GameResult = { gameId: 'gobblet', solved: solved, score: score, durationMs: Date.now() - this.startedAt };
    this.onFinish(res);
  }

  private hintAction(from: number, to: number): string {
    if (from === -1) { return TG('手牌') + '→' + this.coordName(to); }
    return this.coordName(from) + '→' + this.coordName(to);
  }

  private hint(): void {
    if (!this.canAct()) { return; }
    if (this.hintsLeft <= 0) {
      this.msg = TG('提示次数用完了，靠你自己啦！');
      this.sync();
      return;
    }
    Haptics.tap();
    this.hintsLeft -= 1;
    const h: GobHint = this.chooseHint(this.myColor());
    if (h.kind === 'none') {
      this.msg = TG('提示：当前没有可走的步。');
      this.hintFrom = -1;
      this.hintTo = -1;
    } else {
      const label: string = this.hintAction(h.from, h.to);
      if (h.kind === 'win') { this.msg = TG2('提示：{0}——落子后立即三子连线，锁定胜局！', label); }
      else if (h.kind === 'block') { this.msg = TG2('提示：{0}——先堵住对手的三连威胁。', label); }
      else if (h.kind === 'cover') { this.msg = TG2('提示：{0}——盖住更小的棋子，抢下关键格。', label); }
      else if (h.kind === 'move') { this.msg = TG2('提示：{0}——移动顶子，翻开下面的棋子。', label); }
      else { this.msg = TG2('提示：{0}——从手牌落子，占据要点。', label); }
      this.hintFrom = h.from;
      this.hintTo = h.to;
    }
    this.selKind = 0;
    this.selSize = 0;
    this.selCell = -1;
    this.sync();
    const fs: string = h.from === -1 ? 'hand' : (h.from >= 0 ? this.coordName(h.from) : '-');
    const ts: string = h.to >= 0 ? this.coordName(h.to) : '-';
    console.info('GOBBLET_HINT kind=' + h.kind + ' from=' + fs + ' to=' + ts + ' hintsLeft=' + String(this.hintsLeft));
  }

  // ───────── 自测 ─────────

  private sameState(snapS: number[][], snapP: number[], snapA: number[]): boolean {
    if (snapS.length !== this.stacks.length) { return false; }
    for (let i = 0; i < 9; i++) {
      if (snapS[i].length !== this.stacks[i].length) { return false; }
      for (let j = 0; j < snapS[i].length; j++) { if (snapS[i][j] !== this.stacks[i][j]) { return false; } }
    }
    for (let s = 0; s < 3; s++) { if (snapP[s] !== this.resP[s] || snapA[s] !== this.resA[s]) { return false; } }
    return true;
  }

  private cloneStacks(): number[][] {
    const out: number[][] = [];
    for (let i = 0; i < 9; i++) { out.push(this.stacks[i].slice()); }
    return out;
  }

  private runSelfTest(): void {
    this.testing = true;
    const t0: number = Date.now();
    // ---- t1 常量 / 坐标 / 初始局面与 27 步 ----
    let rc1: boolean = true;
    for (let i = 0; i < 9; i++) { if (this.parseCoord(this.coordName(i)) !== i) { rc1 = false; } }
    const p1: boolean = this.hintsOf(0) === 3 && this.hintsOf(1) === 2 && this.hintsOf(2) === 1
      && this.scoreFor(1) === 100 && this.scoreFor(0) === 40 && this.scoreFor(-1) === 20
      && this.coordName(0) === 'A1' && this.coordName(1) === 'B1' && this.coordName(2) === 'C1'
      && this.coordName(3) === 'A2' && this.coordName(4) === 'B2' && this.coordName(8) === 'C3'
      && this.parseCoord('A1') === 0 && this.parseCoord('B2') === 4 && this.parseCoord('C3') === 8
      && this.parseCoord('D4') === -1 && this.parseCoord('A0') === -1 && rc1;
    this.clearGob();
    const mv1: GobMove[] = this.movesOf(1);
    const mv1b: GobMove[] = this.movesOf(2);
    let s1: boolean = mv1.length === 27 && mv1b.length === 27 && !this.hasLine(1) && !this.hasLine(2);
    for (let i = 0; i < mv1.length; i++) {
      if (mv1[i].from !== -1 || mv1[i].cover || mv1[i].to < 0 || mv1[i].to > 8) { s1 = false; }
    }
    let pcount: number = 0;
    let acount: number = 0;
    for (let s = 0; s < 3; s++) { pcount += this.resP[s]; acount += this.resA[s]; }
    const t1: boolean = p1 && s1 && pcount === 6 && acount === 6 && this.topColorAt(0) === 0;
    // ---- t2 手牌放置 / 盖对手小子 / 尺寸合法性 ----
    this.clearGob();
    const r2a: GobRes = this.applyMove(1, { from: -1, size: 1, to: 0, cover: false });
    const placeOK: boolean = this.stacks[0].length === 1 && this.stacks[0][0] === 1 && this.resP[0] === 1 && this.topColorAt(0) === 1;
    this.undoMove(r2a);
    const undo2a: boolean = this.stacks[0].length === 0 && this.resP[0] === 2;
    this.stacks[4] = [11];
    const legal2: boolean = this.moveLegal(1, -1, 2, 4) && !this.moveLegal(1, -1, 1, 4) && this.moveLegal(1, -1, 3, 4);
    const r2b: GobRes = this.applyMove(1, { from: -1, size: 2, to: 4, cover: true });
    const coverOK: boolean = this.stacks[4].length === 2 && this.stacks[4][0] === 11 && this.stacks[4][1] === 2 && r2b.covered === 11
      && this.topColorAt(4) === 1 && this.resP[1] === 1;
    this.undoMove(r2b);
    const undo2b: boolean = this.stacks[4].length === 1 && this.stacks[4][0] === 11 && this.topColorAt(4) === 2 && this.resP[1] === 2;
    this.stacks[4] = [12];
    const sizeOK: boolean = !this.moveLegal(1, -1, 2, 4) && !this.moveLegal(1, -1, 1, 4) && this.moveLegal(1, -1, 3, 4);
    this.stacks[4] = [3];
    const bigOK: boolean = !this.moveLegal(1, -1, 3, 4) && !this.moveLegal(1, -1, 2, 4);
    this.stacks[4] = [];
    this.stacks[0] = [1];
    const ownOK: boolean = !this.moveLegal(1, -1, 1, 0) && this.moveLegal(1, -1, 2, 0);
    this.stacks[0] = [];
    const t2: boolean = placeOK && undo2a && legal2 && coverOK && undo2b && sizeOK && bigOK && ownOK;
    // ---- t3 移动顶子 / 翻开下面棋子 / 盖自己的小子 ----
    this.clearGob();
    this.resP = [0, 0, 0];
    this.resA = [0, 0, 0];
    this.stacks[8] = [11, 3];
    this.stacks[0] = [1];
    const legal3: boolean = this.moveLegal(1, 8, 3, 0) && !this.moveLegal(1, 8, 1, 0) && !this.moveLegal(1, 8, 3, 8);
    const r3: GobRes = this.applyMove(1, { from: 8, size: 3, to: 0, cover: true });
    const moveOK: boolean = this.stacks[0].length === 2 && this.stacks[0][0] === 1 && this.stacks[0][1] === 3
      && this.stacks[8].length === 1 && this.stacks[8][0] === 11 && this.topColorAt(0) === 1 && this.topColorAt(8) === 2
      && r3.covered === 1 && this.resP[0] === 0;
    this.undoMove(r3);
    const undo3: boolean = this.stacks[8].length === 2 && this.stacks[8][1] === 3 && this.topColorAt(8) === 1
      && this.stacks[0].length === 1 && this.stacks[0][0] === 1 && this.resP[0] === 0;
    const t3: boolean = legal3 && moveOK && undo3;
    // ---- t4 被压的棋子不能动 / 同格 / 等大或更大目标非法 ----
    this.clearGob();
    this.resP = [0, 0, 0];
    this.resA = [0, 0, 0];
    this.stacks[0] = [1, 3];
    this.stacks[1] = [12];
    this.stacks[2] = [13];
    const mv4: GobMove[] = this.movesOf(1);
    let all4: boolean = mv4.length === 7;
    let hitBad: boolean = false;
    for (let i = 0; i < mv4.length; i++) {
      const m: GobMove = mv4[i];
      if (m.from !== 0 || m.size !== 3) { all4 = false; }
      if (m.to === 0 || m.to === 2) { hitBad = true; }
      if (!this.moveLegal(1, m.from, m.size, m.to)) { all4 = false; }
    }
    const bad4: boolean = !hitBad && !this.moveLegal(1, 0, 1, 3) && !this.moveLegal(1, 0, 3, 0) && !this.moveLegal(1, 1, 2, 3)
      && !this.moveLegal(1, 0, 3, 2) && this.moveLegal(1, 0, 3, 1);
    const t4: boolean = all4 && bad4;
    // ---- t5 AI：三档合法/确定性 / 立即取胜 / 必堵 ----
    this.clearGob();
    const e1: GobMove = this.pickAiMove(0);
    const n1: GobMove = this.pickAiMove(1);
    const h1: GobMove = this.pickAiMove(2);
    const e2: GobMove = this.pickAiMove(0);
    const n2: GobMove = this.pickAiMove(1);
    const h2: GobMove = this.pickAiMove(2);
    let untouched: boolean = this.resP[0] === 2 && this.resP[1] === 2 && this.resP[2] === 2 && this.resA[0] === 2 && this.resA[1] === 2 && this.resA[2] === 2;
    for (let i = 0; i < 9; i++) { if (this.stacks[i].length !== 0) { untouched = false; } }
    const legalAI: boolean = this.moveLegal(2, e1.from, e1.size, e1.to) && this.moveLegal(2, n1.from, n1.size, n1.to) && this.moveLegal(2, h1.from, h1.size, h1.to);
    const det: boolean = e1.from === e2.from && e1.size === e2.size && e1.to === e2.to && n1.from === n2.from && n1.size === n2.size && n1.to === n2.to && h1.from === h2.from && h1.size === h2.size && h1.to === h2.to;
    let winPick: boolean = true;
    for (let d = 0; d <= 2; d++) {
      this.clearGob();
      this.stacks[0] = [12];
      this.stacks[1] = [12];
      const wm: GobMove = this.pickAiMove(d);
      if (wm.to !== 2 || !this.moveLegal(2, wm.from, wm.size, wm.to)) { winPick = false; continue; }
      const ws: number[][] = [];
      for (let j = 0; j < 9; j++) { ws.push(this.stacks[j].slice()); }
      const wp: number[] = this.resP.slice();
      const wa: number[] = this.resA.slice();
      const wr: GobRes = this.applyMove(2, wm);
      if (!this.hasLine(2)) { winPick = false; }
      this.undoMove(wr);
      if (!this.sameState(ws, wp, wa)) { winPick = false; }
    }
    let blockPick: boolean = true;
    for (let d = 1; d <= 2; d++) {
      this.clearGob();
      this.stacks[0] = [3];
      this.stacks[1] = [3];
      this.resP = [2, 2, 0];
      const bm: GobMove = this.pickAiMove(d);
      if (bm.to !== 2 || !this.moveLegal(2, bm.from, bm.size, bm.to)) { blockPick = false; continue; }
      const br: GobRes = this.applyMove(2, bm);
      const blocked: boolean = !this.canWinNow(1);
      this.undoMove(br);
      if (!blocked) { blockPick = false; }
    }
    const t5: boolean = untouched && legalAI && det && winPick && blockPick && this.resA[0] === 2 && this.resA[1] === 2 && this.resA[2] === 2;
    // ---- t6 提示六类：win / block / cover / move / place / none ----
    this.clearGob();
    this.stacks[0] = [1];
    this.stacks[1] = [1];
    const hWin: GobHint = this.chooseHint(1);
    const winOK: boolean = hWin.kind === 'win' && hWin.to === 2 && hWin.size >= 1 && this.moveLegal(1, hWin.from, hWin.size, hWin.to);
    this.clearGob();
    this.stacks[3] = [12];
    this.stacks[4] = [12];
    this.resA = [2, 2, 0];
    const hBlock: GobHint = this.chooseHint(1);
    let blockOK: boolean = hBlock.kind === 'block' && this.moveLegal(1, hBlock.from, hBlock.size, hBlock.to) && this.resA[2] === 0;
    if (blockOK) {
      const brs: GobRes = this.applyMove(1, { from: hBlock.from, size: hBlock.size, to: hBlock.to, cover: false });
      if (this.canWinNow(2) || this.hasLine(2)) { blockOK = false; }
      this.undoMove(brs);
    }
    this.clearGob();
    this.stacks[4] = [11];
    const hCover: GobHint = this.chooseHint(1);
    const hintCoverOK: boolean = hCover.kind === 'cover' && hCover.from === -1 && hCover.size >= 2 && hCover.to === 4 && this.moveLegal(1, hCover.from, hCover.size, hCover.to);
    this.clearGob();
    this.resP = [0, 0, 0];
    this.resA = [0, 0, 0];
    this.stacks[0] = [3];
    this.stacks[4] = [13];
    const hMove: GobHint = this.chooseHint(1);
    let hintMoveOK: boolean = hMove.kind === 'move' && hMove.from === 0 && hMove.size === 3 && hMove.to !== 4 && this.moveLegal(1, hMove.from, hMove.size, hMove.to);
    let movedLine: boolean = false;
    if (hintMoveOK) {
      const mm: GobMove = { from: hMove.from, size: hMove.size, to: hMove.to, cover: false };
      const mr: GobRes = this.applyMove(1, mm);
      if (this.hasLine(1)) { movedLine = true; }
      this.undoMove(mr);
    }
    if (movedLine) { hintMoveOK = false; }
    this.clearGob();
    const hPlace: GobHint = this.chooseHint(1);
    const hintPlaceOK: boolean = hPlace.kind === 'place' && hPlace.from === -1 && hPlace.to >= 0 && hPlace.to <= 8 && this.moveLegal(1, hPlace.from, hPlace.size, hPlace.to);
    this.clearGob();
    this.resP = [0, 0, 0];
    this.stacks[0] = [1, 13];
    const hNone: GobHint = this.chooseHint(1);
    const noneOK: boolean = hNone.kind === 'none' && hNone.from === -1 && this.movesOf(1).length === 0;
    const t6: boolean = winOK && blockOK && hintCoverOK && hintMoveOK && hintPlaceOK && noneOK;
    // ---- t7 胜负规则（行动方优先）/ 三次重复和棋 ----
    this.clearGob();
    this.stacks[0] = [1];
    this.stacks[1] = [1];
    this.stacks[2] = [1];
    const linePOK: boolean = this.hasLine(1) && !this.hasLine(2) && this.winnerIfMoved(1) === 1 && this.winnerIfMoved(2) === 1;
    this.clearGob();
    this.stacks[3] = [12];
    this.stacks[4] = [12];
    this.stacks[5] = [12];
    const lineAOK: boolean = this.hasLine(2) && !this.hasLine(1) && this.winnerIfMoved(2) === 2 && this.winnerIfMoved(1) === 2;
    this.clearGob();
    this.stacks[0] = [1];
    this.stacks[1] = [1];
    this.stacks[2] = [1];
    this.stacks[3] = [12];
    this.stacks[4] = [12];
    this.stacks[5] = [12];
    const bothOK: boolean = this.hasLine(1) && this.hasLine(2) && this.winnerIfMoved(1) === 1 && this.winnerIfMoved(2) === 2;
    // 三次重复：手牌两枚小子 + 盘面两枚小子，在 C1/C2 与 B1/B2 之间往返两轮
    this.clearGob();
    this.history.push(this.posKey(1));
    this.applyMove(1, { from: -1, size: 1, to: 2, cover: false }); this.notePos(2);
    this.applyMove(2, { from: -1, size: 1, to: 5, cover: false }); this.notePos(1);
    this.applyMove(1, { from: 2, size: 1, to: 1, cover: false }); this.notePos(2);
    this.applyMove(2, { from: 5, size: 1, to: 4, cover: false }); this.notePos(1);
    this.applyMove(1, { from: 1, size: 1, to: 2, cover: false }); this.notePos(2);
    this.applyMove(2, { from: 4, size: 1, to: 5, cover: false }); const c2nd: number = this.notePos(1);
    const midRep: boolean = c2nd === 2 && !this.threefold() && !this.hasLine(1) && !this.hasLine(2);
    this.applyMove(1, { from: 2, size: 1, to: 1, cover: false }); this.notePos(2);
    this.applyMove(2, { from: 5, size: 1, to: 4, cover: false }); this.notePos(1);
    this.applyMove(1, { from: 1, size: 1, to: 2, cover: false }); this.notePos(2);
    this.applyMove(2, { from: 4, size: 1, to: 5, cover: false }); const c3rd: number = this.notePos(1);
    const repOK: boolean = c3rd === 3 && this.threefold() && this.topColorAt(2) === 1 && this.topColorAt(5) === 2
      && this.resP[0] === 1 && this.resA[0] === 1;
    const t7: boolean = linePOK && lineAOK && bothOK && midRep && repOK;
    // ---- t8 多步应用/撤销复原、无步 AI 返回、重置 ----
    this.clearGob();
    const snapS: number[][] = this.cloneStacks();
    const snapP: number[] = this.resP.slice();
    const snapA: number[] = this.resA.slice();
    const key0: string = this.posKey(1);
    const r8a: GobRes = this.applyMove(1, { from: -1, size: 3, to: 0, cover: false });
    const r8b: GobRes = this.applyMove(2, { from: -1, size: 2, to: 4, cover: false });
    const r8c: GobRes = this.applyMove(1, { from: -1, size: 1, to: 1, cover: false });
    const mid8: boolean = this.stacks[0][0] === 3 && this.stacks[4][0] === 12 && this.stacks[1][0] === 1
      && this.topColorAt(0) === 1 && this.topColorAt(1) === 1 && this.topColorAt(4) === 2
      && this.resP[0] === 1 && this.resP[1] === 2 && this.resP[2] === 1 && this.resA[0] === 2 && this.resA[1] === 1 && this.resA[2] === 2
      && this.posKey(2) !== key0;
    this.undoMove(r8c); this.undoMove(r8b); this.undoMove(r8a);
    const restored8: boolean = this.sameState(snapS, snapP, snapA) && this.posKey(1) === key0;
    this.clearGob();
    this.resA = [0, 0, 0];
    this.stacks[0] = [11, 3];
    this.stacks[1] = [12, 3];
    const noMoves: boolean = this.movesOf(2).length === 0;
    const noneAI0: GobMove = this.pickAiMove(0);
    const noneAI1: GobMove = this.pickAiMove(1);
    const noneAI2: GobMove = this.pickAiMove(2);
    const noneAI: boolean = noneAI0.from === -1 && noneAI0.size === 0 && noneAI0.to === -1
      && noneAI1.from === -1 && noneAI1.size === 0 && noneAI1.to === -1 && noneAI2.from === -1 && noneAI2.size === 0 && noneAI2.to === -1;
    const t8: boolean = mid8 && restored8 && noMoves && noneAI;
    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('GOBBLETTEST self=' + (all ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8) + ' ms=' + String(Date.now() - t0));
  }

  // ───────── 界面辅助 ─────────

  private pieceDia(code: number): number {
    if (code === 0) { return 0; }
    const s: number = this.sizeOf(code);
    return s === 3 ? 52 : (s === 2 ? 40 : 26);
  }

  private tokenDia(size: number): number { return size === 3 ? 26 : (size === 2 ? 21 : 16); }

  private fillOf(code: number): string { return this.colorOf(code) === 1 ? GOB_RED : GOB_BLUE; }

  private strokeOf(code: number): string { return this.colorOf(code) === 1 ? GOB_RED_DEEP : GOB_BLUE_DEEP; }

  private glyphOf(code: number): string { return this.colorOf(code) === 1 ? '●' : '○'; }

  private cellAAt(i: number): number { return i < this.cellA.length ? this.cellA[i] : 0; }

  private cellBAt(i: number): number { return i < this.cellB.length ? this.cellB[i] : 0; }

  private cellCAt(i: number): number { return i < this.cellC.length ? this.cellC[i] : 0; }

  private handAt(arr: number[], i: number): number { return i < arr.length ? arr[i] : 2; }

  private cellKey(i: number): string {
    return String(this.cellAAt(i)) + ':' + String(this.cellBAt(i)) + ':' + String(this.cellCAt(i))
      + ':' + String((this.selKind === 2 && this.selCell === i) || this.hintFrom === i || this.hintTo === i);
  }

  private handKey(arr: number[], slot: number, sel: boolean): string {
    return String(slot) + ':' + String(this.handSlots[slot]) + ':' + String(this.hasSlot(arr, slot)) + ':' + String(sel);
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      // RC753：语言文化背景推广批次3——背景层改接 LangCultureBg.art(...)，按当前 App 语言切换 18 语专属淡色文化背景（文化图已预淡化，故透明度改深 0.16 / 浅 0.62）；纯展示，不改玩法/判定/计分。
      // RC747：奥森反馈「底部小插画构图太丑」——原底部小插画改为铺满游戏区的淡色背景（低透明度纯装饰，不拦截触摸；展开规则时隐藏，不参与玩法/判定/计分）。
      // RC728：豆包CLI原生原创水粉插画《河马宝宝的叠套木碗》。只在已读紧凑态置于操作区下方作无字纯装饰；不参与规则/判定/点击，展开长规则时隐藏。
      if (!this.showHelp) {
        Image(LangCultureBg.art($r('app.media.gobblet_hippo_nesting_bowls_art')))
          .width('100%').height('100%').objectFit(ImageFit.Cover).opacity(this.theme.isDark ? 0.16 : 0.62).hitTestBehavior(HitTestMode.None).accessibilityLevel('no')
      }
      Scroll() {
      Column({ space: 5 }) {
      Row({ space: Space.sm }) {
        Text(TG('吞噬井字棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).maxLines(1)
        Text(TG('大子吞小子，先连三子者胜')).fontSize(FontSize.sm).fontColor(Palette.violet).textAlign(TextAlign.End).layoutWeight(1).maxLines(2)
      }
      .width('100%')

      Row({ space: Space.xs }) {
        Text(LanMatch.isActive() ? TG2('红方 · {0}', this.pTops) : TG2('你 红 · 场上 {0}', this.pTops)).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 4, bottom: 4 }).backgroundColor(this.theme.surfaceAlt).borderRadius(12)
        Text(LanMatch.isActive() ? TG2('蓝方 · {0}', this.aTops) : TG2('电脑 蓝 · 场上 {0}', this.aTops)).fontSize(FontSize.xxs).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
          .textAlign(TextAlign.Center).layoutWeight(1).padding({ top: 4, bottom: 4 }).backgroundColor(this.theme.surfaceAlt).borderRadius(12)
      }
      .width('100%')

      Row({ space: Space.sm }) {
        Text(this.over ? TG('本局结束') : (LanMatch.isActive() ? (LanMatch.myTurn() && !LanMatch.isPaused() ? TG('你的回合') : TG('对手回合')) : (this.turn === 0 ? TG('你的回合') : TG('电脑回合')))).fontSize(FontSize.sm).fontWeight(FontWeight.Bold).fontColor(this.theme.ink).layoutWeight(1)
        Button(TG('怎么玩') + (this.showHelp ? ' ▴' : ' ▾')).fontSize(FontSize.xs).fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF').backgroundColor(Palette.violet).height(32).padding({ left: 10, right: 10 })
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .onClick(() => { Haptics.tick(); this.showHelp = !this.showHelp; })
      }
      .width('100%')

      Row({ space: 2 }) {
        Text(LanMatch.isActive() ? (this.myColor() === 1 ? TG('手牌') : TG('对手')) : TG('手牌')).fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).width(76).maxLines(1)
        ForEach(this.handSlots, (s: number, slot: number) => {
          Stack({ alignContent: Alignment.Center }) {
            if (this.hasSlot(this.pHand, slot)) {
              Circle({ width: this.tokenDia(s), height: this.tokenDia(s) }).fill(GOB_RED).stroke(GOB_RED_DEEP).strokeWidth(1.5)
              Text('●').fontSize(s === 3 ? 11 : (s === 2 ? 9 : 7)).fontColor('#FFFFFF').textAlign(TextAlign.Center).width(this.tokenDia(s)).height(this.tokenDia(s)).lineHeight(this.tokenDia(s))
            } else {
              Circle({ width: this.tokenDia(s) - 4, height: this.tokenDia(s) - 4 }).fill('#00000000').stroke(this.theme.inkSoft).strokeWidth(1).opacity(0.3)
            }
          }
          .width(34).height(28).borderRadius(10)
          .backgroundColor(this.selKind === 1 && this.selSize === s ? this.theme.surfaceAlt : Color.Transparent)
          .borderWidth(this.selKind === 1 && this.selSize === s ? 2 : 0).borderColor(Palette.violet)
          .onClick(() => { this.onHand(slot); })
        }, (s: number, slot: number) => this.handKey(this.pHand, slot, this.selKind === 1 && this.selSize === s))
      }
      .width('100%')

      Row({ space: 2 }) {
        Text(LanMatch.isActive() ? (this.myColor() === 2 ? TG('手牌') : TG('对手')) : TG('电脑手牌')).fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).width(76).maxLines(1)
        ForEach(this.handSlots, (s: number, slot: number) => {
          Stack({ alignContent: Alignment.Center }) {
            if (this.hasSlot(this.aHand, slot)) {
              Circle({ width: this.tokenDia(s), height: this.tokenDia(s) }).fill(GOB_BLUE).stroke(GOB_BLUE_DEEP).strokeWidth(1.5).opacity(0.9)
              Text('○').fontSize(s === 3 ? 11 : (s === 2 ? 9 : 7)).fontColor('#FFFFFF').textAlign(TextAlign.Center).width(this.tokenDia(s)).height(this.tokenDia(s)).lineHeight(this.tokenDia(s))
            } else {
              Circle({ width: this.tokenDia(s) - 4, height: this.tokenDia(s) - 4 }).fill('#00000000').stroke(this.theme.inkSoft).strokeWidth(1).opacity(0.3)
            }
          }
          .width(34).height(28)
        }, (s: number, slot: number) => this.handKey(this.aHand, slot, false))
      }
      .width('100%')

      Column({ space: 3 }) {
        ForEach(this.rows, (r: number) => {
          Row({ space: 4 }) {
            ForEach(this.cols, (c: number) => {
              Stack({ alignContent: Alignment.Center }) {
                if (this.cellCAt(r * 3 + c) > 0) {
                  Circle({ width: this.pieceDia(this.cellCAt(r * 3 + c)), height: this.pieceDia(this.cellCAt(r * 3 + c)) })
                    .fill(this.fillOf(this.cellCAt(r * 3 + c))).stroke(this.strokeOf(this.cellCAt(r * 3 + c))).strokeWidth(1).opacity(0.5).offset({ x: 11, y: 11 })
                }
                if (this.cellBAt(r * 3 + c) > 0) {
                  Circle({ width: this.pieceDia(this.cellBAt(r * 3 + c)), height: this.pieceDia(this.cellBAt(r * 3 + c)) })
                    .fill(this.fillOf(this.cellBAt(r * 3 + c))).stroke(this.strokeOf(this.cellBAt(r * 3 + c))).strokeWidth(1).opacity(0.62).offset({ x: 6, y: 6 })
                }
                if (this.cellAAt(r * 3 + c) > 0) {
                  Circle({ width: this.pieceDia(this.cellAAt(r * 3 + c)), height: this.pieceDia(this.cellAAt(r * 3 + c)) })
                    .fill(this.fillOf(this.cellAAt(r * 3 + c))).stroke(this.strokeOf(this.cellAAt(r * 3 + c))).strokeWidth(2)
                  Text(this.glyphOf(this.cellAAt(r * 3 + c))).fontSize(this.cellAAt(r * 3 + c) % 10 === 3 ? 20 : (this.cellAAt(r * 3 + c) % 10 === 2 ? 15 : 11))
                    .fontColor('#FFFFFF').fontWeight(FontWeight.Bold).textAlign(TextAlign.Center)
                    .width(this.pieceDia(this.cellAAt(r * 3 + c))).height(this.pieceDia(this.cellAAt(r * 3 + c))).lineHeight(this.pieceDia(this.cellAAt(r * 3 + c)))
                }
              }
              .width(72).height(72).backgroundColor(this.theme.surface).borderRadius(12)
              .borderWidth(((this.selKind === 2 && this.selCell === r * 3 + c) || this.hintFrom === r * 3 + c || this.hintTo === r * 3 + c) ? 2 : 0)
              .borderColor(Palette.violet)
              .onClick(() => { this.onCell(r * 3 + c); })
            }, (c: number) => String(r) + ':' + String(c) + ':' + this.cellKey(r * 3 + c))
          }
        }, (r: number) => String(r) + ':' + this.cellKey(r * 3) + ':' + this.cellKey(r * 3 + 1) + ':' + this.cellKey(r * 3 + 2))
      }
      .backgroundColor(this.theme.surfaceAlt).borderRadius(16).padding(5)

      Text(this.msg).fontSize(FontSize.sm).fontColor(this.theme.inkSoft).maxLines(7)
        .width('100%').textAlign(TextAlign.Center)

      Row({ space: Space.xs }) {
        Button(TG('提示') + ' (' + String(this.hintsLeft) + ')').fontSize(FontSize.sm).fontWeight(FontWeight.Bold)
          .padding({ left: 2, right: 2 })
          .backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).layoutWeight(1)
          .enabled(!this.over && this.canAct())
          .onClick(() => { this.hint(); })
        Button(TG('重开')).fontSize(FontSize.sm).backgroundColor(this.theme.surfaceAlt).fontColor(this.theme.ink).height(36).layoutWeight(1)
          .onClick(() => {
            Haptics.tap();
            if (LanMatch.isActive()) { LanMatch.sendRestartReq(); } else { this.reset(); }
          })
      }
      .width('100%')

      if (!LanMatch.isActive()) {
        if (this.showHelp) {
          Text(TG('规则：3×3 棋盘，双方各有大、中、小棋子 2 枚。每回合可：① 从手牌放一枚到空格，或盖住任何更小的棋子（包括自己的）；② 移动盘面上己方可见的顶子到空格或盖住更小的棋子，移走后露出下面被盖的棋子。先让 3 枚己方顶子横、竖或斜连成一线者胜；若行动后双方同时三连，判行动方胜。同一局面出现三次则和棋（本作规则）。电脑：简单 1 层、普通 2 层、困难 3 层 α-β，只读公开棋盘。胜 100、和 40、负 20 分。'))
            .fontSize(FontSize.xxs).fontColor(this.theme.inkSoft).textAlign(TextAlign.Center).maxLines(11)
        }
      }


    }
      .width('100%')
      .constraintSize({ maxWidth: 420 })
      .padding({ left: Space.md, right: Space.md, top: 4, bottom: Space.lg })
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
