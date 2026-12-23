/**
 * 亚马逊棋 / Amazons —— 10×10，四后走子再射箭（第 395 款）
 *
 * 规则（Walter Zamkauskas, 1988）：
 *  · 10×10 棋盘，每方两枚「亚马逊」（走法同国际象棋皇后：横/竖/斜，任意距离，不能穿过棋子或箭）；
 *  · 每回合两步：先把**一枚亚马逊**走到空格，再从**落点**沿八方向射一支箭到空格；
 *    箭落下的格子从此永久阻塞（双方都不能通过或落脚）；
 *  · 没有任何合法走法的一方判负（棋盘被箭封死），不存在和棋；
 *  · 先手 = 白（先行动）。
 *
 * AI（不做弊、不送子）：一步搜索 —— 枚举自己的走法 × 箭位，评估
 *   「自身活动步数 − 对手活动步数」，再按「靠近中心」打破平手；受时间限制做采样。
 *
 * 自测：AMZTEST（初始/合法走/非法走/箭阻挡/封死判负/确定性）、AMZWHYTEST（讲解文案）。
 */

import { FontSize, Space, Radius, Palette, Theme, Accent } from '../core/Design';
import { promptAction } from '@kit.ArkUI';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanMatch, Side } from '../core/LanMatch';
import { LanRace } from '../core/LanRace';

const N: number = 10;
const EMPTY: number = 0;
const BLOCK: number = -1;
const W: number = 1;
const B: number = 2;

@Component
export struct GAmazons {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private turn: number = W;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private phase: number = 0;      // 0 选子 / 1 选落点 / 2 射箭
  @State private sel: number = -1;
  @State private land: number = -1;
  @State private movesOut: number[] = [];
  @State private hintFrom: number = -1;
  @State private hotSeat: boolean = false;

  private cs: number = 32;
  private canvasW: number = 320;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private tick: number = 0;
  /** 走子历史（每步: a*10000+t*100+r），供悔棋 */
  private hist: number[] = [];

  aboutToAppear(): void {
    LanRace.noteStart();
    this.fit();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.startedAt = Date.now();
    if (LanMatch.isActive()) { this.msg = TG('联机对局：等对手'); }
    this.runSelfTest();
    this.runWhyTest();
  }

  onRestart(): void {
    this.cancelAi();
    this.reset();
    this.startedAt = Date.now();
  }

  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private fit(): void {
    // 联机时底部有喊话浮层：棋盘收一圈，让自带按钮行落到浮层上方（§970）
    const hf: number = LanMatch.isActive() ? 0.40 : 0.52;
    this.cs = Math.max(22, Math.floor(Math.min(Bp.width - 40, Bp.height * hf) / N));
    this.canvasW = this.cs * N;
  }

  // ───────── 规则（数据层，自测直接调用）─────────

  private initCells(): number[] {
    const c: number[] = [];
    for (let i = 0; i < N * N; i++) { c.push(EMPTY); }
    // 白：(row9,col3) 与 (row6,col0)；黑：(row0,col3) 与 (row3,col0)
    c[9 * N + 3] = W;
    c[6 * N + 0] = W;
    c[0 * N + 3] = B;
    c[3 * N + 0] = B;
    return c;
  }

  private onBoard(i: number): boolean { return i >= 0 && i < N * N; }

  private rowOf(i: number): number { return Math.floor(i / N); }
  private colOf(i: number): number { return i % N; }

  /** 皇后步可达的落点列表（不穿子/箭） */
  private queenMoves(c: number[], from: number): number[] {
    const out: number[] = [];
    const dirs: number[] = [-N, N, -1, 1, -N - 1, -N + 1, N - 1, N + 1];
    const r0: number = this.rowOf(from);
    const c0: number = this.colOf(from);
    for (let k = 0; k < dirs.length; k++) {
      const d: number = dirs[k];
      let cur: number = from + d;
      while (this.onBoard(cur)) {
        const rr: number = this.rowOf(cur);
        const cc: number = this.colOf(cur);
        const dr: number = Math.abs(rr - r0);
        const dc: number = Math.abs(cc - c0);
        // 横向与纵向之外的斜线，要保证行列差相等
        if (d === -1 || d === 1) {
          if (rr !== r0) { break; }
        } else if (d === -N || d === N) {
          if (cc !== c0) { break; }
        } else if (dr !== dc) {
          break;
        }
        if (c[cur] !== EMPTY) { break; }
        out.push(cur);
        cur = cur + d;
      }
    }
    return out;
  }

  /**
   * RC617：与queenMoves完全相同的八方向射线规则，只返回可达数，不分配/填充落点数组。
   * 供AI活动度评分remainingFor使用；走法生成仍用allMovesFor/queenMoves原实现。
   */
  private countQueenMoves(c: number[], from: number): number {
    let count: number = 0;
    const dirs: number[] = [-N, N, -1, 1, -N - 1, -N + 1, N - 1, N + 1];
    const r0: number = this.rowOf(from);
    const c0: number = this.colOf(from);
    for (let k = 0; k < dirs.length; k++) {
      const d: number = dirs[k];
      let cur: number = from + d;
      while (this.onBoard(cur)) {
        const rr: number = this.rowOf(cur);
        const cc: number = this.colOf(cur);
        const dr: number = Math.abs(rr - r0);
        const dc: number = Math.abs(cc - c0);
        if (d === -1 || d === 1) {
          if (rr !== r0) { break; }
        } else if (d === -N || d === N) {
          if (cc !== c0) { break; }
        } else if (dr !== dc) {
          break;
        }
        if (c[cur] !== EMPTY) { break; }
        count++;
        cur = cur + d;
      }
    }
    return count;
  }

  private legalQueenMove(c: number[], from: number, to: number): boolean {
    const mv: number[] = this.queenMoves(c, from);
    for (let i = 0; i < mv.length; i++) { if (mv[i] === to) { return true; } }
    return false;
  }

  /** 某一方的全部走法（只算走子，不含箭位），用于 AI 与判负 */
  private allMovesFor(c: number[], side: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < c.length; i++) {
      if (c[i] !== side) { continue; }
      const mv: number[] = this.queenMoves(c, i);
      for (let k = 0; k < mv.length; k++) { out.push(i * 100 + mv[k]); }
    }
    return out;
  }

  /** 落子（走亚马逊）——纯数据 */
  private applyMove(c: number[], from: number, to: number): boolean {
    if (c[from] !== W && c[from] !== B) { return false; }
    if (!this.legalQueenMove(c, from, to)) { return false; }
    c[to] = c[from];
    c[from] = EMPTY;
    return true;
  }

  /** 射箭——纯数据 */
  private applyArrow(c: number[], from: number, to: number): boolean {
    // 箭从「亚马逊落点」射出，起点必然有己方棋子 ⇒ 只要求目标为空
    if (!this.onBoard(from) || !this.onBoard(to)) { return false; }
    if (c[to] !== EMPTY) { return false; }
    const mv: number[] = this.queenMoves(c, from);
    let ok: boolean = false;
    for (let i = 0; i < mv.length; i++) { if (mv[i] === to) { ok = true; break; } }
    if (!ok) { return false; }
    c[to] = BLOCK;
    return true;
  }

  private remainingFor(c: number[], side: number): number {
    let total: number = 0;
    for (let i = 0; i < c.length; i++) {
      if (c[i] === side) { total += this.countQueenMoves(c, i); }
    }
    return total;
  }

  // ───────── UI 流程 ─────────

  private reset(): void {
    this.cells = this.initCells();
    this.turn = W;
    this.over = false;
    this.phase = 0;
    this.sel = -1;
    this.land = -1;
    this.movesOut = [];
    this.hist = [];
    this.hintFrom = -1;
    this.msg = TG('白方先走：点自己的亚马逊');
    this.tick++;
    this.draw();
  }

  private mySideNum(): number { return LanMatch.mySide() === Side.HOST ? W : B; }

  private canAct(): boolean {
    if (this.over) { return false; }
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.hotSeat || this.turn === W;
  }

  private tapCell(i: number): void {
    if (!this.onBoard(i) || this.over) { return; }
    if (this.phase === 0) {
      if (this.cells[i] !== this.turn) { return; }
      if (!this.canAct()) { return; }
      this.sel = i;
      this.movesOut = this.queenMoves(this.cells, i);
      if (this.movesOut.length === 0) { this.msg = TG('它被堵死了，换一枚'); return; }
      this.phase = 1;
      this.msg = TG('点一个落点');
      Haptics.tap();
      this.tick++;
      this.draw();
      return;
    }
    if (this.phase === 1) {
      if (!this.canAct()) { return; }
      if (!this.legalQueenMove(this.cells, this.sel, i)) { return; }
      this.land = i;
      this.movesOut = this.queenMoves(this.cells, i);
      this.phase = 2;
      this.msg = TG('点一个地方射箭，封住它');
      Haptics.tap();
      this.tick++;
      this.draw();
      return;
    }
    // phase 2: 射箭
    if (!this.canAct()) { return; }
    const c: number[] = this.cells.slice();
    // 先把亚马逊移过去，再射箭（箭从落点出发）
    if (!this.applyMove(c, this.sel, this.land)) { return; }
    if (!this.applyArrow(c, this.land, i)) { return; }
    if (LanMatch.isActive()) { LanMatch.record('m' + String(this.sel) + '-' + String(this.land) + '-' + String(i)); }
    this.hist.push(this.sel * 10000 + this.land * 100 + i);
    this.cells = c;
    this.phase = 0;
    this.sel = -1;
    this.land = -1;
    this.movesOut = [];
    this.hintFrom = -1;
    Haptics.tap();
    this.turn = this.turn === W ? B : W;
    this.afterTurn();
  }

  private afterTurn(): void {
    const opp: number = this.turn;
    const mv: number = this.remainingFor(this.cells, opp);
    if (mv === 0) {
      const winner: number = opp === W ? B : W;
      this.finish(winner);
      return;
    }
    this.msg = (this.turn === W ? TG('白方') : TG('黑方')) + TG('走子');
    this.tick++;
    this.draw();
    this.scheduleAi();
  }

  private finish(winner: number): void {
    this.over = true;
    const iWon: boolean = LanMatch.isActive() ? winner === this.mySideNum() : winner === W;
    this.msg = (winner === W ? TG('白方') : TG('黑方')) + TG('胜：对手无处可走');
    this.tick++;
    this.draw();
    if (this.testing) { return; }
    const res: GameResult = {
      gameId: 'amazons', solved: iWon,
      score: iWon ? 700 : 200,
      durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  private applyRemote(d: string): void {
    if (this.over || !LanMatch.isActive() || d.length < 6) { return; }
    if (!this.applyRemoteData(d)) { return; }
    this.tick++;
    this.draw();
    const opp: number = this.turn;
    if (this.remainingFor(this.cells, opp) === 0) { this.finish(opp === W ? B : W); }
  }

  /** 纯数据：把对手的一步应用到棋盘上 */
  private applyRemoteData(d: string): boolean {
    if (d.charAt(0) !== 'm') { return false; }
    const parts: string[] = d.substring(1).split('-');
    if (parts.length !== 3) { return false; }
    const a: number = Number.parseInt(parts[0], 10);
    const t: number = Number.parseInt(parts[1], 10);
    const r: number = Number.parseInt(parts[2], 10);
    const c: number[] = this.cells.slice();
    if (!this.applyMove(c, a, t)) { return false; }
    if (!this.applyArrow(c, t, r)) { return false; }
    this.cells = c;
    this.hist.push(a * 10000 + t * 100 + r);
    this.turn = this.turn === W ? B : W;
    this.phase = 0;
    this.sel = -1;
    this.land = -1;
    this.movesOut = [];
    this.msg = (this.turn === W ? TG('白方') : TG('黑方')) + TG('走子');
    return true;
  }

  // ───────── AI / 提示 / 讲解 ─────────

  /** 一步评估：自身活动步数 − 对手活动步数，平手看中心距离 */
  private scoreAfter(c0: number[], side: number, a: number, t: number, r: number): number {
    const c: number[] = c0.slice();
    if (!this.applyMove(c, a, t)) { return -9999; }
    if (!this.applyArrow(c, t, r)) { return -9999; }
    const me: number = this.remainingFor(c, side);
    const opp: number = this.remainingFor(c, side === W ? B : W);
    const centerDist: number = Math.abs(this.rowOf(t) - 4.5) + Math.abs(this.colOf(t) - 4.5);
    return (me - opp) * 10 - centerDist;
  }

  /**
   * RC618：候选生成外层已合法applyMove到cAfterMove且已验证arrow格为空时，直接在该局部盘面临时落箭、
   * 复用只计数活动度、立即恢复EMPTY。评分公式与scoreAfter逐值相同，仅省重复slice/合法性搜索。
   * scoreAfter保留为独立参考实现；t10逐项核对两者得分相等及盘面恢复。
   */
  private scorePlacedArrow(cAfterMove: number[], side: number, dest: number, arrow: number): number {
    if (!this.onBoard(arrow) || cAfterMove[arrow] !== EMPTY) { return -9999; }
    cAfterMove[arrow] = BLOCK;
    const me: number = this.remainingFor(cAfterMove, side);
    const opp: number = this.remainingFor(cAfterMove, side === W ? B : W);
    cAfterMove[arrow] = EMPTY;
    const centerDist: number = Math.abs(this.rowOf(dest) - 4.5) + Math.abs(this.colOf(dest) - 4.5);
    return (me - opp) * 10 - centerDist;
  }

  /**
   * RC621：真正的对手最佳回应估计（困难第二层）。对对手合法走法均匀抽样至多maxReplies个，
   * 每个走法后枚举落点全部合法箭位，用已优化计数评分取对手最大正差分（>=0）。
   * 只读cAfterMove：每次在局部slice上applyMove；落箭评分会自动恢复EMPTY。没有合法回应返回0。
   * 旧的循环重复计算同一常数并未模拟对手；现在才实际"走一步并射箭"比较回应收益。
   */
  private bestReplyScore(cAfterMove: number[], oppSide: number, maxReplies: number): number {
    const replies: number[] = this.allMovesFor(cAfterMove, oppSide);
    if (replies.length === 0 || maxReplies <= 0) { return 0; }
    const stride: number = Math.max(1, Math.ceil(replies.length / maxReplies));
    let best: number = 0;
    for (let i = 0; i < replies.length; i += stride) {
      const moveCode: number = replies[i];
      const from: number = Math.floor(moveCode / 100);
      const to: number = moveCode % 100;
      const c3: number[] = cAfterMove.slice();
      if (!this.applyMove(c3, from, to)) { continue; }
      const arrows: number[] = this.queenMoves(c3, to);
      for (let j = 0; j < arrows.length; j++) {
        const replyScore: number = this.scorePlacedArrow(c3, oppSide, to, arrows[j]);
        if (replyScore > best) { best = replyScore; }
      }
    }
    return best;
  }

  /** RC615：困难搜索的收手判据（纯函数，供bestMove与自测共用）。rank=0永不提前收手，保证有合法着。 */
  private hardBudgetStop(rank: number, elapsedMs: number): boolean {
    return rank > 0 && elapsedMs > 700;
  }

  /** 返回 [from, to, arrow]；找不到返回空。难度影响搜索面：简单抽样、困难两层 */
  private bestMove(): number[] {
    const side: number = this.turn;
    const diff: number = GameDiff.of('amazons');
    const mine: number[] = this.allMovesFor(this.cells, side);
    if (mine.length === 0) { return []; }
    const t0: number = Date.now();
    const stride: number = diff === 0 ? Math.max(1, Math.ceil(mine.length / 24))
      : (mine.length > 120 ? Math.ceil(mine.length / 120) : 1);
    const cands: number[] = [];   // 编码 a*100000 + t*1000 + r
    const scores: number[] = [];
    for (let i = 0; i < mine.length; i = i + stride) {
      const a: number = Math.floor(mine[i] / 100);
      const t: number = mine[i] % 100;
      const c1: number[] = this.cells.slice();
      if (!this.applyMove(c1, a, t)) { continue; }
      const dirs: number[] = [-N, N, -1, 1, -N - 1, -N + 1, N - 1, N + 1];
      const r0: number = this.rowOf(t);
      const c0: number = this.colOf(t);
      for (let k = 0; k < dirs.length; k++) {
        let cur: number = t + dirs[k];
        let step: number = 1;
        const maxStep: number = diff === 0 ? 1 : 3;
        while (this.onBoard(cur) && step <= maxStep) {
          const rr: number = this.rowOf(cur);
          const cc: number = this.colOf(cur);
          const dr: number = Math.abs(rr - r0);
          const dc: number = Math.abs(cc - c0);
          const d: number = dirs[k];
          if (d === -1 || d === 1) { if (rr !== r0) { break; } }
          else if (d === -N || d === N) { if (cc !== c0) { break; } }
          else if (dr !== dc) { break; }
          if (c1[cur] !== EMPTY) { break; }
          // RC618：c1已是合法落子后盘面且cur为空，直接临时占箭评分并恢复，避免每个候选整盘复制重验。
          const sc: number = this.scorePlacedArrow(c1, side, t, cur);
          cands.push(a * 100000 + t * 1000 + cur);
          scores.push(sc);
          cur = cur + dirs[k];
          step++;
        }
      }
    }
    if (cands.length === 0) { return []; }
    // 排序取前若干
    const order: number[] = [];
    for (let i = 0; i < cands.length; i++) { order.push(i); }
    order.sort((x: number, y: number) => scores[y] - scores[x]);
    let topN: number = diff === 0 ? Math.min(5, order.length) : Math.min(6, order.length);
    if (diff === 2 && cands.length > 500) { topN = Math.min(4, order.length); }
    let best: number[] = [];
    let bestScore: number = -1e9;
    for (let k = 0; k < topN; k++) {
      // 时间预算：困难档最多 700ms，超了就收手（宁可稍弱，不许卡 UI）
      // RC613/RC615：至少先算完第一个候选再允许超时收手；判据抽为纯函数，自测无需每次启动跑重搜索。
      if (diff === 2 && this.hardBudgetStop(k, Date.now() - t0)) { break; }
      const idx: number = order[k];
      const code: number = cands[idx];
      const a: number = Math.floor(code / 100000);
      const t2: number = Math.floor((code % 100000) / 1000);
      const r: number = code % 1000;
      let sc: number = scores[idx];
      if (diff === 2) {
        // RC621：真正枚举抽样对手走子+所有合法落箭，取对手最大正回应差分，按60%权重扣减。
        const c2: number[] = this.cells.slice();
        this.applyMove(c2, a, t2);
        this.applyArrow(c2, t2, r);
        const oppBest: number = this.bestReplyScore(c2, side === W ? B : W, 12);
        sc = sc - oppBest * 0.6;
      }
      if (sc > bestScore) { bestScore = sc; best = [a, t2, r]; }
    }
    if (diff === 0 && order.length > 1) {
      // 简单：在前几名里随机，避免每局第一步都一样
      const pick: number = order[Math.floor(Math.random() * Math.min(4, order.length))];
      const code: number = cands[pick];
      best = [Math.floor(code / 100000), Math.floor((code % 100000) / 1000), code % 1000];
    }
    console.info('AMZAI diff=' + String(diff) + ' cands=' + String(cands.length) + ' ms=' + String(Date.now() - t0));
    return best;
  }

  /** 悔棋：撤销最近一步；人机模式连撤「AI 的回应 + 自己那步」，回到自己走子 */
  private undoMove(): void {
    if (this.over || this.hist.length === 0 || LanMatch.isActive()) { return; }
    this.cancelAi();
    const revert = (code: number): void => {
      const a: number = Math.floor(code / 10000);
      const to: number = Math.floor((code % 10000) / 100);
      const r: number = code % 100;
      const c: number[] = this.cells.slice();
      c[a] = c[to];
      c[to] = EMPTY;
      c[r] = EMPTY;
      this.cells = c;
      this.turn = c[a];
    };
    let last: number = this.hist.pop() as number;
    revert(last);
    if (!this.hotSeat) {
      // 人机：如果退回到黑方回合，说明刚才那步是 AI 的 ⇒ 再退一步回到白方
      if (this.turn === B && this.hist.length > 0) {
        last = this.hist.pop() as number;
        revert(last);
      }
    }
    this.phase = 0;
    this.sel = -1;
    this.land = -1;
    this.movesOut = [];
    this.hintFrom = -1;
    this.over = false;
    this.msg = (this.turn === W ? TG('白方') : TG('黑方')) + TG('走子') + ' · ' + TG('已悔棋');
    this.tick++;
    this.draw();
  }

  private hint(): void {
    if (this.over || !this.canAct()) { return; }
    const mv: number[] = this.bestMove();
    if (mv.length < 3) { return; }
    this.hintFrom = mv[0];
    // 讲解：这一步到底图什么（给玩家看，也给「为什么」用）
    const meBefore: number = this.remainingFor(this.cells, this.turn);
    const oppBefore: number = this.remainingFor(this.cells, this.turn === W ? B : W);
    const c: number[] = this.cells.slice();
    this.applyMove(c, mv[0], mv[1]);
    this.applyArrow(c, mv[1], mv[2]);
    const meAfter: number = this.remainingFor(c, this.turn);
    const oppAfter: number = this.remainingFor(c, this.turn === W ? B : W);
    const code: number = this.whyCode(meBefore, oppBefore, meAfter, oppAfter, mv[0], mv[1]);
    this.msg = TG('建议：') + this.hintReason(code, GameDiff.of('amazons'));
    this.tick++;
    this.draw();
  }

  private scheduleAi(): void {
    if (this.testing || this.over || this.hotSeat || LanMatch.isActive()) { return; }
    if (this.turn !== B) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiPlay(); }, 360);
  }

  private aiPlay(): void {
    if (this.over || this.turn !== B) { return; }
    const mv: number[] = this.bestMove();
    if (mv.length < 3) { this.finish(W); return; }
    const c: number[] = this.cells.slice();
    if (!this.applyMove(c, mv[0], mv[1])) { return; }
    if (!this.applyArrow(c, mv[1], mv[2])) { return; }
    this.cells = c;
    this.hist.push(mv[0] * 10000 + mv[1] * 100 + mv[2]);
    this.turn = W;
    this.tick++;
    this.draw();
    this.afterTurn();
  }

  private whyText(code: number): string {
    if (code === 1) { return TG('这一步扩大自己的活动空间'); }
    if (code === 2) { return TG('这一步封住对手的路'); }
    if (code === 3) { return TG('这一手靠近中心'); }
    return TG('这是当前评估给出的选择');
  }

  /**
   * RC634：简单档是随机抽候选，不能借用最优/封路等理由冒充选择动机。
   * 全部简单档统一披露随机且不一定最好；普通/困难保留按实际变化生成的whyCode事实理由。
   */
  private hintReason(code: number, diff: number): string {
    if (diff === 0) { return TG('简单档随机选的，不一定最好'); }
    return this.whyText(code);
  }

  /**
   * RC632：只按实际前后计数/位置选择能成立的讲解理由。
   * 保留原优先阈值；未达阈值时必须真的更靠近中心才可声称“靠近中心”，
   * 否则只陈述实际发生的活动度变化；都不成立才用引擎兜底文案，不再无条件夸称靠中心。
   */
  private whyCode(meBefore: number, oppBefore: number, meAfter: number, oppAfter: number,
    from: number, to: number): number {
    if (oppBefore - oppAfter >= 8) { return 2; }
    if (meAfter - meBefore >= 8) { return 1; }
    const fromDist: number = Math.abs(this.rowOf(from) - 4.5) + Math.abs(this.colOf(from) - 4.5);
    const toDist: number = Math.abs(this.rowOf(to) - 4.5) + Math.abs(this.colOf(to) - 4.5);
    if (toDist < fromDist) { return 3; }
    if (oppAfter < oppBefore) { return 2; }
    if (meAfter > meBefore) { return 1; }
    return 0;
  }

  private runWhyTest(): void {
    const a: boolean = this.whyText(1) === TG('这一步扩大自己的活动空间');
    const b: boolean = this.whyText(2) === TG('这一步封住对手的路');
    const c: boolean = this.whyText(3) === TG('这一手靠近中心');
    const d: boolean = this.whyText(0) === TG('这是当前评估给出的选择');
    const e: boolean = this.hintReason(2, 0) === TG('简单档随机选的，不一定最好')
      && this.hintReason(0, 0) === TG('简单档随机选的，不一定最好')
      && this.hintReason(2, 2) === TG('这一步封住对手的路')
      && this.hintReason(0, 1) === TG('这是当前评估给出的选择');
    console.info('AMZWHYTEST self=' + ((a && b && c && d && e) ? 'PASS' : 'FAIL'));
  }

  private runSelfTest(): void {
    this.testing = true;
    const saved: number[] = this.cells;
    const savedTurn: number = this.turn;

    // 1) 初始：4 枚亚马逊、无箭
    const c0: number[] = this.initCells();
    let wN: number = 0; let bN: number = 0;
    for (let i = 0; i < c0.length; i++) {
      if (c0[i] === W) { wN++; } else if (c0[i] === B) { bN++; }
    }
    const t1: boolean = wN === 2 && bN === 2;

    // 2) 合法走 + 非法走
    const t2: boolean = this.legalQueenMove(c0, 9 * N + 3, 9 * N + 7)
      && !this.legalQueenMove(c0, 9 * N + 3, 9 * N + 3)     // 原地不动
      && !this.legalQueenMove(c0, 0 * N + 3, 9 * N + 3);    // 目标被占

    // 3) 走子 + 射箭后：原格空、箭格阻塞、活动数变化
    const c1: number[] = c0.slice();
    const mok: boolean = this.applyMove(c1, 9 * N + 3, 6 * N + 3);
    const aok: boolean = this.applyArrow(c1, 6 * N + 3, 3 * N + 3);
    const t3: boolean = mok && aok && c1[9 * N + 3] === EMPTY && c1[3 * N + 3] === BLOCK;

    // 4) 箭格不可穿越：被箭挡住后不能越过去
    const t4: boolean = !this.legalQueenMove(c1, 6 * N + 3, 0 * N + 3);

    // 5) 封死判负：黑方只剩一枚且八方向全被箭堵死
    const dead: number[] = [];
    for (let i = 0; i < N * N; i++) { dead.push(EMPTY); }
    dead[0] = B;
    dead[1] = BLOCK; dead[N] = BLOCK; dead[N + 1] = BLOCK;
    const t5: boolean = this.remainingFor(dead, B) === 0;

    // 6) 确定性：同一串操作两次结果一致
    const r1: number[] = this.initCells();
    const r2: number[] = this.initCells();
    this.applyMove(r1, 9 * N + 3, 6 * N + 3); this.applyArrow(r1, 6 * N + 3, 3 * N + 3);
    this.applyMove(r2, 9 * N + 3, 6 * N + 3); this.applyArrow(r2, 6 * N + 3, 3 * N + 3);
    let same: boolean = true;
    for (let i = 0; i < r1.length; i++) { if (r1[i] !== r2[i]) { same = false; break; } }
    const t6: boolean = same;

    // 7) 难度路由：--ps diff 的强制值必须真的改变 GameDiff.of
    const keep: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('amazons') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('amazons') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keep);
    const t7: boolean = hardOk && easyOk;

    // 8) RC615：纯判据真值表。rank=0即使候选生成已超预算也不停（否则best空、Hint/AI失着）；
    // rank>0且严格超700ms才收手。只测O(1)函数，不在每次启动重复跑困难搜索。
    const t8: boolean = !this.hardBudgetStop(0, 99999) && !this.hardBudgetStop(1, 700)
      && this.hardBudgetStop(1, 701) && this.hardBudgetStop(4, 5000);

    // 9) RC617：计数实现与完整走法数组长度逐项等价（初始、走射后、只剩一枚被封死的盘面，双方）。
    let countEquivalent: boolean = true;
    for (let ci = 0; ci < 3; ci++) {
      const board: number[] = ci === 0 ? c0 : (ci === 1 ? c1 : dead);
      for (let side = W; side <= B; side++) {
        if (this.remainingFor(board, side) !== this.allMovesFor(board, side).length) { countEquivalent = false; }
      }
    }
    const t9: boolean = countEquivalent;

    // 10) RC618：已验证落子盘面的原地占箭评分须与独立参考scoreAfter逐值相同，且恢复箭格为空。
    let scoreEquivalent: boolean = true;
    const refBoard: number[] = this.initCells();
    const refMoves: number[] = this.allMovesFor(refBoard, W);
    if (refMoves.length > 0) {
      const sampleIdx: number[] = [0, Math.floor(refMoves.length / 2), refMoves.length - 1];
      for (let si = 0; si < sampleIdx.length; si++) {
        const code: number = refMoves[sampleIdx[si]];
        const from: number = Math.floor(code / 100);
        const dest: number = code % 100;
        const placed: number[] = refBoard.slice();
        if (!this.applyMove(placed, from, dest)) { scoreEquivalent = false; continue; }
        const arrows: number[] = this.queenMoves(placed, dest);
        const cap: number = Math.min(3, arrows.length);
        for (let ai = 0; ai < cap; ai++) {
          const arrow: number = arrows[ai];
          const refScore: number = this.scoreAfter(refBoard, W, from, dest, arrow);
          const fastScore: number = this.scorePlacedArrow(placed, W, dest, arrow);
          if (refScore !== fastScore || placed[arrow] !== EMPTY) { scoreEquivalent = false; }
        }
      }
    }
    const t10: boolean = scoreEquivalent;

    // 11) RC621：真实对手回应。maxReplies=1应等于独立手工评估首个对手走法+其全部落箭最大值；
    // 抽样至多12个的回报不得低于只取首个回应；无合法回应必须为0，且不得污染输入c0盘面。
    let replyEquivalent: boolean = true;
    const oppFirstMoves: number[] = this.allMovesFor(refBoard, B);
    const probeReply: number[] = refBoard.slice();
    let manualBest: number = 0;
    if (oppFirstMoves.length > 0) {
      const firstCode: number = oppFirstMoves[0];
      const firstFrom: number = Math.floor(firstCode / 100);
      const firstTo: number = firstCode % 100;
      if (!this.applyMove(probeReply, firstFrom, firstTo)) { replyEquivalent = false; }
      const probeArrows: number[] = this.queenMoves(probeReply, firstTo);
      for (let j = 0; j < probeArrows.length; j++) {
        const v: number = this.scorePlacedArrow(probeReply, B, firstTo, probeArrows[j]);
        if (v > manualBest) { manualBest = v; }
      }
    }
    const replyOne: number = this.bestReplyScore(refBoard, B, 1);
    const replySampled: number = this.bestReplyScore(refBoard, B, 12);
    if (replyOne !== manualBest || replySampled < replyOne) { replyEquivalent = false; }
    if (this.bestReplyScore(dead, B, 12) !== 0) { replyEquivalent = false; }
    for (let i = 0; i < refBoard.length; i++) { if (refBoard[i] !== c0[i]) { replyEquivalent = false; break; } }
    const t11: boolean = replyEquivalent;

    // 12) RC632：理由必须与实际数量/中心变化相符。更大数值的差分仍是“更靠中心”，
    // 但中心没更近时绝不能返回3；活动仅小幅改善仍可作真实理由，全无改善才用0兜底。
    const center: number = 4 * N + 4;
    const corner: number = 0;
    const whyTruth: boolean =
      this.whyCode(10, 10, 10, 2, center, center) === 2 &&
      this.whyCode(10, 10, 18, 10, center, center) === 1 &&
      this.whyCode(10, 10, 10, 10, corner, center) === 3 &&
      this.whyCode(10, 10, 10, 10, center, corner) === 0 &&
      this.whyCode(10, 10, 10, 9, center, corner) === 2 &&
      this.whyCode(10, 10, 11, 10, center, corner) === 1 &&
      this.whyCode(10, 10, 10, 10, center, center) === 0 &&
      this.whyCode(10, 10, 10, 10, corner, 2 * N + 2) === 3 &&
      this.whyCode(10, 10, 10, 10, 4 * N + 3, 4 * N + 4) === 3;
    const t12: boolean = whyTruth;

    this.cells = saved;
    this.turn = savedTurn;
    this.testing = false;
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9 && t10 && t11 && t12;
    console.info('AMZTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3)
      + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6)
      + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t9=' + String(t9) + ' t10=' + String(t10) + ' t11=' + String(t11)
      + ' t12=' + String(t12));
  }

  // ───────── 绘制 ─────────

  private draw(): void {
    if (!this.ready) { return; }
    const w: number = this.canvasW;
    this.ctx.clearRect(0, 0, w, w);
    const light: string = Skin.def().boardLight;
    const dark: string = Skin.def().boardDark;
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        const x: number = c * this.cs;
        const y: number = r * this.cs;
        this.ctx.fillStyle = ((r + c) % 2 === 0) ? light : dark;
        this.ctx.fillRect(x, y, this.cs, this.cs);
        const idx: number = r * N + c;
        // 射箭阶段：逻辑上亚马逊已到落点 ⇒ 视觉上也画到落点（避免玩家以为"没走成"）
        const atLanding: boolean = this.phase === 2 && idx === this.land;
        const movedAway: boolean = this.phase === 2 && idx === this.sel;
        let v: number = this.cells[idx];
        if (movedAway) { v = EMPTY; }
        if (atLanding) { v = this.turn; }
        const cx: number = x + this.cs / 2;
        const cy: number = y + this.cs / 2;
        if (v === BLOCK) {
          this.ctx.beginPath();
          this.ctx.moveTo(cx - this.cs * 0.18, cy - this.cs * 0.18);
          this.ctx.lineTo(cx + this.cs * 0.18, cy + this.cs * 0.18);
          this.ctx.moveTo(cx + this.cs * 0.18, cy - this.cs * 0.18);
          this.ctx.lineTo(cx - this.cs * 0.18, cy + this.cs * 0.18);
          this.ctx.lineWidth = 3;
          this.ctx.strokeStyle = Skin.def().boardLine;
          this.ctx.stroke();
        } else if (v === W || v === B) {
          this.ctx.beginPath();
          this.ctx.arc(cx, cy, this.cs * 0.36, 0, Math.PI * 2);
          this.ctx.fillStyle = v === W ? Skin.def().pieceWhite : Skin.def().pieceBlack;
          this.ctx.fill();
          this.ctx.lineWidth = 2;
          this.ctx.strokeStyle = v === W ? '#2B2B2B' : '#D8D8D8';
          this.ctx.stroke();
          if ((idx === this.sel && this.phase !== 2) || idx === this.hintFrom || atLanding) {
            this.ctx.beginPath();
            this.ctx.arc(cx, cy, this.cs * 0.45, 0, Math.PI * 2);
            this.ctx.lineWidth = 3;
            this.ctx.strokeStyle = Palette.violet;
            this.ctx.stroke();
          }
        }
        // 可用落点提示
        if (this.phase > 0) {
          for (let k = 0; k < this.movesOut.length; k++) {
            if (this.movesOut[k] === idx) {
              this.ctx.beginPath();
              this.ctx.arc(cx, cy, this.cs * 0.12, 0, Math.PI * 2);
              this.ctx.fillStyle = Palette.violet;
              this.ctx.fill();
            }
          }
        }
      }
    }
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(TG('亚马逊棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(this.phase === 0 ? TG('走子') : (this.phase === 1 ? TG('落点') : TG('射箭')))
          .fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm)
        .fontColor(this.theme.inkSoft)
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Canvas(this.ctx)
        .width(this.canvasW).height(this.canvasW)
        .borderRadius(Radius.sm)
        .onReady(() => { this.ready = true; this.draw(); })
        .onClick((e: ClickEvent) => {
          const col: number = Math.floor(e.x / this.cs);
          const row: number = Math.floor(e.y / this.cs);
          if (col < 0 || col >= N || row < 0 || row >= N) { return; }
          this.tapCell(row * N + col);
        })

      Row({ space: Space.sm }) {
        Button(TG('提示')).fontSize(FontSize.xs)
          .backgroundColor(Palette.violet).fontColor('#FFFFFF')
          .height(44).padding({ left: 8, right: 8 }).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('悔棋')).fontSize(FontSize.xs)
          .visibility(LanMatch.isActive() ? Visibility.None : Visibility.Visible)
          .backgroundColor(Skin.surfaceBg(this.theme.surfaceAlt))
          .fontColor(Skin.inkColor(this.theme.ink))
          .height(44).padding({ left: 8, right: 8 }).layoutWeight(1)
          .onClick(() => {
            Haptics.tap();
            if (LanMatch.isActive()) {
              // 联机不允许悔棋（奥森 2026-12-14 指示）：只保留单人/本地悔棋
              this.msg = TG('联机对局不允许悔棋');
              this.tick++;
              this.draw();
              return;
            }
            this.undoMove();
          })
      }
      .width('100%')
      // RC613：三键等宽时英语「2 players」被排成「2 …」。操作键与模式键分两行：
      // 提示/悔棋各半宽，双人切换独占整行；事件、文案、颜色和状态逻辑原样保留。
      Button(this.hotSeat ? (TG('双人') + ' ✓') : TG('双人')).fontSize(FontSize.sm)
        .visibility(LanMatch.isActive() ? Visibility.None : Visibility.Visible)
        .backgroundColor(this.hotSeat ? Palette.emerald : Skin.surfaceBg(this.theme.surfaceAlt))
        .fontColor(this.hotSeat ? '#FFFFFF' : Skin.inkColor(this.theme.ink))
        .height(44).padding({ left: 8, right: 8 }).width('100%')
        .onClick(() => {
          Haptics.tap();
          this.hotSeat = !this.hotSeat;
          this.cancelAi();
          this.msg = this.hotSeat ? TG('双人：轮流走') : (TG('人机：你执白'));
          this.tick++;
          this.draw();
          if (!this.hotSeat) { this.scheduleAi(); }
        })
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
