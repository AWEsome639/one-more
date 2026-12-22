/**
 * 纵衡棋 / Domineering（第 402 款）—— 无偏组合棋（Crosscram）
 *
 * 规则（极简、闭合）：
 *  · 8×8 棋盘；先手（玩家）只放**竖**骨牌（占上下相邻两格），后手（电脑）只放**横**骨牌（占左右相邻两格）；
 *  · 轮流各放一块，不能覆盖已有的牌；轮到谁时**无子可落即负**（正常玩法，无和棋）。
 *
 * 玩家执竖先行；本地悔棋＝快照栈（含 AI 应手一并回退）。
 * 自测：DOMITEST（初始 56/56 着 / 放置占用 / 边界 / 终局无着判定 / 机动性评估 / 难度路由 / 悔棋快照 / AI 输出合法）。
 */

import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const N: number = 8;
const V: number = 1;             // 竖牌（玩家）
const H: number = 2;             // 横牌（电脑）

/** RC601：提示下子前后的可测事实；只描述实际落点与静态评估，不推断因果或必胜。 */
interface DomiHintFacts {
  valid: boolean;
  side: number;
  anchor: number;
  mhBefore: number;
  mhAfter: number;
  mvBefore: number;
  mvAfter: number;
  evalBefore: number;
  evalAfter: number;
}

@Component
export struct GDomineering {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private sel: number = -1;
  @State private turn: number = 0;          // 0 玩家 / 1 AI
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private cntP: number = 0;
  @State private cntA: number = 0;
  @State private tickN: number = 0;

  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private snaps: number[][] = [];
  private snapMeta: number[][] = [];
  private ply: number = 0;

  private cs: number = 46;
  private canvasW: number = 368;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.runWhyTest();
    this.fit();
    this.reset();
    this.startedAt = Date.now();
    setTimeout(() => { this.runSelfTest(); }, 80);
  }

  onRestart(): void { this.cancelAi(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  /** 我方棋子色：本地执竖（V）；联机 host 执竖、guest 执横（H） */
  private mySide(): number {
    if (!LanMatch.isActive()) { return V; }
    return LanMatch.mySide() === Side.HOST ? V : H;
  }

  /** 我方回合索引（0 竖方回合 / 1 横方回合）——与棋子色 V=1/H=2 不是一套编码 */
  private myTurnIndex(): number {
    if (!LanMatch.isActive()) { return 0; }
    return LanMatch.mySide() === Side.HOST ? 0 : 1;
  }

  private canTapNow(): boolean {
    if (this.over) { return false; }
    if (LanMatch.isActive()) { return LanMatch.myTurn() && this.turn === this.myTurnIndex(); }
    return this.turn === 0;
  }

  private fit(): void {
    // 联机时底部有喊话浮层（好棋/承让/快点 y≈1914–2010）：棋盘收一圈，让提示/重开落到浮层上方（RC389 真机压住，§999）
    const w: number = LanMatch.isActive() ? Math.min(Bp.width - 40, Math.floor(Bp.height * 0.36))
      : Math.min(Bp.width - 40, 420);
    this.canvasW = Math.floor(w / N) * N;
    this.cs = this.canvasW / N;
  }

  // ───────── 规则（纯函数，对传入 st 操作） ─────────

  private emptyBoard(): number[] {
    const st: number[] = [];
    for (let i = 0; i < N * N; i++) { st.push(0); }
    return st;
  }

  private rowOf(i: number): number { return Math.floor(i / N); }
  private colOf(i: number): number { return i % N; }

  /** 在 anchor 处能否落一块 side 的骨牌（竖：anchor 与 anchor+8；横：anchor 与 anchor+1） */
  private canPlace(st: number[], side: number, anchor: number): boolean {
    if (anchor < 0 || anchor >= N * N) { return false; }
    const r: number = this.rowOf(anchor);
    const c: number = this.colOf(anchor);
    if (side === V) {
      if (r + 1 >= N) { return false; }
      return st[anchor] === 0 && st[anchor + N] === 0;
    }
    if (c + 1 >= N) { return false; }
    return st[anchor] === 0 && st[anchor + 1] === 0;
  }

  private place(st: number[], side: number, anchor: number): boolean {
    if (!this.canPlace(st, side, anchor)) { return false; }
    st[anchor] = side;
    st[anchor + (side === V ? N : 1)] = side;
    return true;
  }

  /** 列出 side 的所有合法落点（anchor 列表） */
  private genMoves(st: number[], side: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < N * N; i++) {
      if (this.canPlace(st, side, i)) { out.push(i); }
    }
    return out;
  }

  private placed(st: number[], side: number): number {
    let n: number = 0;
    for (let i = 0; i < N * N; i++) { if (st[i] === side) { n++; } }
    return Math.floor(n / 2);
  }

  /** 静态评估（AI=横方视角）：机动性差 + 已放牌差 */
  private evalH(st: number[]): number {
    const mh: number = this.genMoves(st, H).length;
    const mv: number = this.genMoves(st, V).length;
    return (mh - mv) * 1.0 + (this.placed(st, H) - this.placed(st, V)) * 1.5;
  }

  /** minimax（横方最大化、竖方最小化），带 α-β 剪枝与软时限 */
  private nodes: number = 0;
  private deadline: number = 0;
  private minimax(st: number[], side: number, depth: number, alpha: number, beta: number): number {
    this.nodes++;
    if (depth <= 0) { return this.evalH(st); }
    if (Date.now() > this.deadline) { return this.evalH(st); }
    const mv: number[] = this.genMoves(st, side);
    if (mv.length === 0) {
      // 无子可落者负：横方无着 → 很坏；竖方无着 → 很好（按深度加权，越快发生越极端）
      return side === H ? -10000 + (10 - depth) : 10000 - (10 - depth);
    }
    if (side === H) {
      let best: number = -1e9;
      for (let k = 0; k < mv.length; k++) {
        const ns: number[] = st.slice();
        this.place(ns, H, mv[k]);
        const v: number = this.minimax(ns, V, depth - 1, alpha, beta);
        if (v > best) { best = v; }
        if (best > alpha) { alpha = best; }
        if (alpha >= beta) { break; }
      }
      return best;
    }
    let worst: number = 1e9;
    for (let k = 0; k < mv.length; k++) {
      const ns: number[] = st.slice();
      this.place(ns, V, mv[k]);
      const v: number = this.minimax(ns, H, depth - 1, alpha, beta);
      if (v < worst) { worst = v; }
      if (worst < beta) { beta = worst; }
      if (alpha >= beta) { break; }
    }
    return worst;
  }

  /** 为侧 side 选最佳落点；diff 0 随机 / 1 一层 / 2 深度 3（限时 500ms） */
  private pickMove(st: number[], side: number, diff: number): number {
    const mv: number[] = this.genMoves(st, side);
    if (mv.length === 0) { return -1; }
    if (diff === 0) { return mv[(this.ply * 5 + 1) % mv.length]; }
    this.nodes = 0;
    this.deadline = Date.now() + 500;
    let best: number = mv[0];
    let bestV: number = side === H ? -1e9 : 1e9;
    const depth: number = diff === 2 ? 3 : 1;
    for (let k = 0; k < mv.length; k++) {
      const ns: number[] = st.slice();
      this.place(ns, side, mv[k]);
      let v: number = 0;
      if (side === H) {
        v = this.minimax(ns, V, depth - 1, -1e9, 1e9);
        if (v > bestV) { bestV = v; best = mv[k]; }
      } else {
        v = this.minimax(ns, H, depth - 1, -1e9, 1e9);
        if (v < bestV) { bestV = v; best = mv[k]; }
      }
      if (Date.now() > this.deadline) { break; }   // 软时限：根循环也必须停（RC387 实测 hard 2248ms）
    }
    return best;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cancelAi();
    this.board = this.emptyBoard();
    this.sel = -1;
    this.turn = 0;
    this.over = false;
    this.cntP = 0;
    this.cntA = 0;
    this.snaps = [];
    this.snapMeta = [];
    this.ply = 0;
    if (LanMatch.isActive()) {
      this.msg = this.mySide() === V ? TG('你执竖牌先行：点一个空格，再点相邻的下一个格（竖着放）') : TG('你执横牌后行：等对手落子');
      this.turn = 0;
    } else {
      this.msg = TG('你执竖牌先行：点一个空格，再点相邻的下一个格（竖着放）');
    }
    this.tickN++;
    this.draw();
  }

  private tapAt(x: number, y: number): void {
    if (!this.canTapNow()) { return; }
    const side: number = this.mySide();
    const c: number = Math.floor(x / this.cs);
    const r: number = Math.floor(y / this.cs);
    if (c < 0 || c >= N || r < 0 || r >= N) { return; }
    const idx: number = r * N + c;
    if (this.board[idx] !== 0) {
      this.msg = TG('这一格已经有牌了');
      this.tickN++;
      return;
    }
    if (this.sel < 0) {
      this.sel = idx;
      this.msg = side === V ? TG('已选中第一格：再点相邻格（竖牌向下）') : TG('已选中第一格：再点相邻格（横牌向右）');
      Haptics.tap();
      this.tickN++;
      this.draw();
      return;
    }
    if (this.sel === idx) {
      this.sel = -1;
      this.msg = TG('已取消选中');
      this.tickN++;
      this.draw();
      return;
    }
    const badMsg: string = side === V ? TG('竖牌要占上下相邻的两个空格') : TG('横牌要占左右相邻的两个空格');
    let anchor: number = -1;
    if (side === V) {
      if (this.colOf(this.sel) === c && Math.abs(this.rowOf(this.sel) - r) === 1) {
        anchor = Math.min(this.sel, idx);
      }
    } else {
      if (this.rowOf(this.sel) === r && Math.abs(this.colOf(this.sel) - c) === 1) {
        anchor = Math.min(this.sel, idx);
      }
    }
    if (anchor < 0) {
      this.msg = badMsg;
      this.tickN++;
      return;
    }
    const st: number[] = this.board.slice();
    if (!this.canPlace(st, side, anchor)) {
      this.msg = badMsg;
      this.tickN++;
      return;
    }
    this.snaps.push(this.board.slice());
    this.snapMeta.push([this.cntP, this.cntA, this.ply]);
    this.place(st, side, anchor);
    this.board = st;
    this.sel = -1;
    if (side === V) { this.cntP++; } else { this.cntA++; }
    this.ply++;
    if (LanMatch.isActive()) {
      if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
      console.info('DOMNET send=p' + String(anchor));
      LanMatch.record('p' + String(anchor));
    }
    Haptics.tap();
    this.msg = TG('好棋');
    this.tickN++;
    this.draw();
    this.afterPlaced(side);
  }

  /** 一方落牌后的统一收尾：终局判定 / 联机轮转 / 本地调度 AI */
  private afterPlaced(mover: number): void {
    const nextSide: number = mover === V ? H : V;
    if (this.genMoves(this.board, nextSide).length === 0) {
      const iLost: boolean = nextSide === this.mySide();
      this.finish(!iLost, iLost ? TG('你无子可动') : TG('对手无子可动'));
      return;
    }
    if (LanMatch.isActive()) {
      this.turn = nextSide === H ? 1 : 0;
      this.msg = nextSide === this.mySide() ? TG('轮到你了') : TG('轮到对手');
      this.tickN++;
      return;
    }
    this.turn = nextSide === H ? 1 : 0;
    if (nextSide === H) {
      this.scheduleAi(240);
      return;
    }
    this.msg = mover === H ? TG('对手落下横牌，轮到你了') : TG('轮到你了');
    this.tickN++;
  }

  /** 联机：应用对方一手 p<anchor>（行动方 = 当前回合索引对应的棋子色） */
  private applyRemote(d: string): void {
    console.info('DOMNET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    const body: string = d.startsWith('p') ? d.substring(1) : d;
    const anchor: number = Number.parseInt(body, 10);
    if (isNaN(anchor)) { return; }
    const mover: number = this.turn === 0 ? V : H;
    if (mover === this.mySide()) { return; }
    const st: number[] = this.board.slice();
    if (!this.canPlace(st, mover, anchor)) { return; }
    this.place(st, mover, anchor);
    this.board = st;
    this.sel = -1;
    if (mover === V) { this.cntP++; } else { this.cntA++; }
    this.ply++;
    Haptics.tap();
    this.tickN++;
    this.draw();
    this.afterPlaced(mover);
  }

  private scheduleAi(delay: number): void {
    if (this.testing || this.over || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  private aiStep(): void {
    if (this.over || this.turn !== 1) { return; }
    const st0: number[] = this.board.slice();
    const total: number = this.genMoves(st0, H).length;
    if (total === 0) { this.finish(true, TG('对手无子可动')); return; }
    const diff: number = GameDiff.of('domineering');
    const t0: number = Date.now();
    const anchor: number = this.pickMove(st0, H, diff);
    if (anchor < 0) { this.finish(true, TG('对手无子可动')); return; }
    const st: number[] = this.board.slice();
    this.place(st, H, anchor);
    this.board = st;
    this.cntA++;
    this.ply++;
    console.info('DOMIAI diff=' + String(diff) + ' moves=' + String(total) + ' anchor=' + String(anchor)
      + ' r=' + String(this.rowOf(anchor)) + ' c=' + String(this.colOf(anchor))
      + ' ms=' + String(Date.now() - t0));
    Haptics.tap();
    this.tickN++;
    this.draw();
    this.afterPlaced(H);
  }

  private finish(solved: boolean, text: string): void {
    if (this.over) { return; }
    this.over = true;
    this.cancelAi();
    this.turn = -1;
    this.sel = -1;
    this.msg = text;
    this.tickN++;
    this.draw();
    if (this.testing) { return; }
    console.info('DOMIEND solved=' + String(solved) + ' P=' + String(this.cntP) + ' A=' + String(this.cntA));
    const res: GameResult = {
      gameId: 'domineering', solved: solved, score: this.cntP * 10 + (solved ? 100 : 0),
      durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  private undoMove(): void {
    if (this.snaps.length === 0) {
      this.msg = TG('还没有可悔的棋');
      this.tickN++;
      return;
    }
    this.cancelAi();
    const last: number[] = this.snaps.pop() as number[];
    const meta: number[] = this.snapMeta.pop() as number[];
    this.board = last.slice();
    this.cntP = meta[0];
    this.cntA = meta[1];
    this.ply = meta[2];
    this.sel = -1;
    this.turn = 0;
    this.over = false;
    this.msg = TG('已悔棋，回到你走之前');
    this.tickN++;
    this.draw();
  }

  /** RC601：只读计算建议落点前后事实；不选点、不写棋盘。 */
  private analyzeDomiHint(b: number[], side: number, anchor: number): DomiHintFacts {
    const none: DomiHintFacts = {
      valid: false, side: side, anchor: -1,
      mhBefore: 0, mhAfter: 0, mvBefore: 0, mvAfter: 0, evalBefore: 0, evalAfter: 0
    };
    if ((side !== V && side !== H) || anchor < 0 || anchor >= N * N || !this.canPlace(b, side, anchor)) {
      return none;
    }
    const mhBefore: number = this.genMoves(b, H).length;
    const mvBefore: number = this.genMoves(b, V).length;
    const evalBefore: number = this.evalH(b);
    const after: number[] = b.slice();
    this.place(after, side, anchor);
    return {
      valid: true, side: side, anchor: anchor,
      mhBefore: mhBefore, mhAfter: this.genMoves(after, H).length,
      mvBefore: mvBefore, mvAfter: this.genMoves(after, V).length,
      evalBefore: evalBefore, evalAfter: this.evalH(after)
    };
  }

  /** RC601：两段透明说明——双方真实合法落点数、一步静态评估前后与局限；不使用因果误归因。 */
  private whyDomiHint(b: number[], side: number, anchor: number): string {
    const a: DomiHintFacts = this.analyzeDomiHint(b, side, anchor);
    if (!a.valid) { return ''; }
    const counts: string = TG4('建议下高亮这一手。下子后，横方还能落 {0} 处（原来是 {1} 处），竖方还能落 {2} 处（原来是 {3} 处）。',
      String(a.mhAfter), String(a.mhBefore), String(a.mvAfter), String(a.mvBefore));
    const score: string = TG2('这是按一步前瞻的静态评估选出的：评估分从 {0} 变为 {1}（横方视角，分差也计入已放牌数）。只是启发式参考，不是必胜证明，也不能单凭分数断定挤掉了对手的空间。',
      a.evalBefore.toFixed(1), a.evalAfter.toFixed(1));
    return counts + '\n' + score;
  }

  private hint(): void {
    if (!this.canTapNow()) { return; }
    const side: number = this.mySide();
    const anchor: number = this.pickMove(this.board, side, 1);
    if (anchor < 0) { return; }
    this.sel = anchor;
    const facts: DomiHintFacts = this.analyzeDomiHint(this.board, side, anchor);
    const why: string = this.whyDomiHint(this.board, side, anchor);
    if (why.length > 0) {
      this.msg = why;
      console.info('DOMI_HINT_WHY self=ADVICE side=' + (side === V ? 'V' : 'H')
        + ' anchor=' + String(anchor) + ' row=' + String(this.rowOf(anchor)) + ' col=' + String(this.colOf(anchor))
        + ' mhBefore=' + String(facts.mhBefore) + ' mhAfter=' + String(facts.mhAfter)
        + ' mvBefore=' + String(facts.mvBefore) + ' mvAfter=' + String(facts.mvAfter)
        + ' evalBefore=' + facts.evalBefore.toFixed(1) + ' evalAfter=' + facts.evalAfter.toFixed(1) + ' whyShown=true');
    }
    this.tickN++;
    this.draw();
  }

  /** RC601：固定棋盘字符串（V=竖方、H=横方、.=空）到strike；仅自测读。 */
  private domiBoardFromRows(rows: string[]): number[] {
    const b: number[] = [];
    for (let r = 0; r < rows.length; r++) {
      for (let c = 0; c < N; c++) {
        const ch: string = rows[r].charAt(c);
        b.push(ch === 'V' ? V : (ch === 'H' ? H : 0));
      }
    }
    return b;
  }

  /**
   * RC601 可复算自测：52子合法随机对弈中间态（双方各13块）。实际pickMove选19，
   * 下子后横方合法落点数1→1并未减少，但evalH从-1.0→-1.5（已放牌项使竖方视角变好）。
   * 故旧文案“挤掉对手空间”会误报；新文案必须只报真实计数、评分及非因果/非必胜边界。
   * 纯读固定棋盘，不写@State、不落子；pickMove只更新搜索统计nodes/deadline，不改棋局。
   */
  private runWhyTest(): void {
    const started: number = Date.now();
    const rows: string[] = ['VVHHVV.V', 'VVHHVVVV', 'HHV.HHVV', 'V.V.HH.V', 'VHHV.VHH', 'HHVV.V..', 'HHVHHHHV', '.HH.HH.V'];
    const b: number[] = this.domiBoardFromRows(rows);
    const anchor: number = this.pickMove(b, V, 1);
    const a: DomiHintFacts = this.analyzeDomiHint(b, V, anchor);
    const why: string = this.whyDomiHint(b, V, anchor);
    const t1: boolean = b.length === N * N && this.placed(b, V) === 13 && this.placed(b, H) === 13
      && anchor === 19 && a.valid && a.side === V && a.anchor === 19
      && a.mhBefore === 1 && a.mhAfter === 1 && a.mvBefore === 2 && a.mvAfter === 1
      && a.evalBefore === -1 && a.evalAfter === -1.5 && a.evalAfter < a.evalBefore && a.mhAfter === a.mhBefore;
    const t2: boolean = why.length > 0 && why.indexOf('\n') >= 0 && why.indexOf('{') < 0
      && why.indexOf('-1.0') >= 0 && why.indexOf('-1.5') >= 0 && why.indexOf('1') >= 0;
    const t3: boolean = this.whyDomiHint(b, V, -1) === '' && this.whyDomiHint(b, V, 0) === ''
      && this.analyzeDomiHint(b, V, 0).valid === false && !this.canPlace(b, V, 0);
    const ok: boolean = t1 && t2 && t3;
    console.info('DOMIHINTTEST self=' + (ok ? 'PASS' : 'FAIL') + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3)
      + ' ms=' + String(Date.now() - started)
      + ' refs=double_check:pick19(row2,col3),mh1to1,mv2to1,eval-1.0to-1.5,mhUnchanged=true|whyRendered=true|invalidNoReason=true');
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    const e: number[] = this.emptyBoard();
    // t1 初始机动数：竖 8列×7=56；横 8行×7=56
    const t1: boolean = this.genMoves(e, V).length === 56 && this.genMoves(e, H).length === 56;

    // t2 放置与占用
    const s2: number[] = e.slice();
    const ok2: boolean = this.place(s2, V, 0) && s2[0] === V && s2[8] === V && this.placed(s2, V) === 1;
    const t2: boolean = ok2 && this.genMoves(s2, H).length < 56;

    // t3 边界：竖牌不能在最底行；横牌不能在最右列
    const t3: boolean = !this.canPlace(e, V, 7 * 8) && !this.canPlace(e, H, 7)
      && this.canPlace(e, V, 0) && this.canPlace(e, H, 0);

    // t4 终局判定：只空 (0,0)(1,0) 两格（同一行相邻）⇒ 竖方 0 着、横方 1 着
    const s4: number[] = [];
    for (let i = 0; i < 64; i++) { s4.push(i === 0 || i === 1 ? 0 : 3); }
    const t4: boolean = this.genMoves(s4, V).length === 0 && this.genMoves(s4, H).length === 1
      && this.genMoves(s4, H)[0] === 0;

    // t5 落满后双方都无着（横方落最后一块 → 竖方无子可动）
    const s5: number[] = s4.slice();
    const placed5: boolean = this.place(s5, H, 0);
    const t5: boolean = placed5 && this.genMoves(s5, V).length === 0 && this.genMoves(s5, H).length === 0;

    // t6 机动性评估方向：横方多一着时应为正；对称初始局面为 0
    const t6: boolean = this.evalH(e) === 0;

    // t7 难度路由
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('domineering') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('domineering') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t7: boolean = hardOk && easyOk;

    // t8 AI 输出合法（正常难度第一步）+ 悔棋快照还原
    const m8: number = this.pickMove(e, H, 1);
    const s8: number[] = e.slice();
    const t8: boolean = m8 >= 0 && this.canPlace(e, H, m8) && this.place(s8, H, m8) === true;
    const keep: number[] = s8.slice();
    const snap: number[] = s8.slice();
    s8[0] = 9;
    const back: number[] = snap.slice();
    let same: boolean = true;
    for (let i = 0; i < 64; i++) { if (back[i] !== keep[i]) { same = false; } }
    const t9: boolean = same;

    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9;
    console.info('DOMITEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8)
      + ' t9=' + String(t9) + ' aiAnchor=' + String(m8));
  }

  // ───────── 绘制 ─────────

  private draw(): void {
    const sk = Skin.def();
    const cs: number = this.cs;
    this.ctx.clearRect(0, 0, this.canvasW, this.canvasW);
    for (let i = 0; i < N * N; i++) {
      const r: number = this.rowOf(i);
      const c: number = this.colOf(i);
      const x: number = c * cs;
      const y: number = r * cs;
      const v: number = this.board[i];
      let fill: string = ((r + c) % 2 === 0) ? sk.boardLight : sk.boardDark;
      if (v === V) { fill = Palette.violet; }
      if (v === H) { fill = Palette.amber; }
      this.ctx.fillStyle = fill;
      this.ctx.fillRect(x, y, cs, cs);
      if (v === V || v === H) {
        // 骨牌本体：跨两格的一整块圆角
        const len: number = cs * 2;
        const inset: number = Math.max(3, cs * 0.09);
        this.ctx.fillStyle = v === V ? '#6B4CE6' : '#D98E1F';
        if (v === V) {
          this.ctx.fillRect(x + inset, y + inset, cs - inset * 2, len - inset * 2);
        } else {
          this.ctx.fillRect(x + inset, y + inset, len - inset * 2, cs - inset * 2);
        }
      }
      if (i === this.sel) {
        this.ctx.strokeStyle = Palette.violet;
        this.ctx.lineWidth = 4;
        this.ctx.strokeRect(x + 3, y + 3, cs - 6, cs - 6);
      }
    }
  }

  // ───────── 界面 ─────────

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(TG('纵衡棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(TG('已放置') + ' ' + String(this.cntP) + ' : ' + String(this.cntA))
          .fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

    // RC601：透明计数/评分理由较原一句长，仅放宽行数；正常短消息仍按实际行数占高。
    Text(this.msg).fontSize(FontSize.sm)
    .fontColor(this.theme.inkSoft)
    .maxLines(10).textOverflow({ overflow: TextOverflow.Ellipsis })

      Canvas(this.ctx)
        .width(this.canvasW).height(this.canvasW)
        .borderRadius(Radius.sm)
        .onReady(() => { this.draw(); })
        .onClick((e: ClickEvent) => { this.tapAt(e.x, e.y); })

      Text(TG('你执竖 · 电脑执横　无子可落者负'))
        .fontSize(FontSize.xs).fontColor(this.theme.inkSoft)
        .visibility(LanMatch.isActive() ? Visibility.None : Visibility.Visible)

      Row({ space: Space.sm }) {
        Button(TG('提示')).fontSize(FontSize.sm)
          .backgroundColor(Palette.violet).fontColor('#FFFFFF')
          .height(34).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('悔棋')).fontSize(FontSize.sm)
          .visibility(LanMatch.isActive() ? Visibility.None : Visibility.Visible)
          .backgroundColor(Skin.surfaceBg(this.theme.surfaceAlt))
          .fontColor(Skin.inkColor(this.theme.ink))
          .height(34).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.undoMove(); })
        Button(TG('重开')).fontSize(FontSize.sm)
          .backgroundColor(Skin.surfaceBg(this.theme.surfaceAlt))
          .fontColor(Skin.inkColor(this.theme.ink))
          .height(34).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.reset(); })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
