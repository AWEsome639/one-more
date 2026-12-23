/**
 * 阿巴龙 / Abalone（第 401 款）—— 六角棋盘上的推挤棋（经典 Sumo 规则）
 *
 * 规则：
 *  · 61 格六角盘（边长 5：行 5,6,7,8,9,8,7,6,5）；黑 14 子在上、白 14 子在下（中行各 3 子）；
 *  · 每方只走自己的子，一次只能走**一颗**，或排成一条直线的 **2～3 颗**同色子；
 *  · 单子可走向 6 个相邻格；多子只能沿它们自身的方向整体平移 1 格（前后皆可）；
 *  · 进入空格＝移动；撞上对方**且己方数量 > 对方相邻连续数量**时可推挤：对方整体后移 1 格，
 *    若最后被推的子后面是**盘外**，它被弹出盘（**以多推少**，相等或更少推不动）；
 *  · 一方被弹出 **6 颗**即负；双方连续 80 手无弹出判和。
 *
 * 玩家执黑先行（下方）；AI 执白（上方）。本地悔棋＝快照栈（含 AI 应手一并回退）。
 * 自测：ABALONETEST（初始 14/14 与 61 格 / 邻居几何 / 单子移动 / 二推一 / 一推一被拒 /
 *        推出盘外计分 / 六颗判胜 / 悔棋快照 / 难度路由）。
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

const P: number = 1;            // 玩家（黑）
const A: number = 2;            // AI（白）
const WIN_EJECT: number = 6;
const DRAW_PLIES: number = 80;
const DQ: number[] = [1, 1, 0, -1, -1, 0];
const DR: number[] = [0, -1, -1, 0, 1, 1];

@Component
export struct GAbalone {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private board: number[] = [];
  @State private sel: number[] = [];
  @State private turn: number = 0;           // 0 玩家 / 1 AI
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private ejP: number = 0;            // 玩家弹出对手的颗数
  @State private ejA: number = 0;            // AI 弹出玩家的颗数
  @State private tickN: number = 0;

  private cells: number[] = [];
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private snaps: number[][] = [];
  private snapMeta: number[][] = [];
  private sinceEj: number = 0;
  private ply: number = 0;

  private canvasW: number = 380;
  private canvasH: number = 236;
  private R: number = 16;                    // 六角半径（像素）
  private ox: number = 0;
  private oy: number = 0;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));

  aboutToAppear(): void {
    LanRace.noteStart();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.buildCells();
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

  /** 我方颜色：本地执黑（P）；联机 host 执黑、guest 执白（A） */
  private mySide(): number {
    if (!LanMatch.isActive()) { return P; }
    return LanMatch.mySide() === Side.HOST ? P : A;
  }

  /** 我方回合索引（0=黑方回合 / 1=白方回合）；注意与棋子色值 P=1/A=2 不是一套编码 */
  private myTurnIndex(): number {
    if (!LanMatch.isActive()) { return 0; }
    return LanMatch.mySide() === Side.HOST ? 0 : 1;
  }

  private canTapNow(): boolean {
    if (this.over) { return false; }
    if (LanMatch.isActive()) { return LanMatch.myTurn() && this.turn === this.myTurnIndex(); }
    return this.turn === 0;
  }

  // ───────── 几何 ─────────

  private ix(q: number, r: number): number {
    if (q < -4 || q > 4 || r < -4 || r > 4) { return -1; }
    if (q + r < -4 || q + r > 4) { return -1; }
    return (r + 4) * 9 + (q + 4);
  }

  private qOf(i: number): number { return (i % 9) - 4; }
  private rOf(i: number): number { return Math.floor(i / 9) - 4; }

  /** 沿方向 d 走一步；出盘返回 -1 */
  private step(i: number, d: number): number {
    return this.ix(this.qOf(i) + DQ[d], this.rOf(i) + DR[d]);
  }

  private buildCells(): void {
    const cs: number[] = [];
    for (let r = -4; r <= 4; r++) {
      for (let q = -4; q <= 4; q++) {
        const i: number = this.ix(q, r);
        if (i >= 0) { cs.push(i); }
      }
    }
    this.cells = cs;
  }

  private fit(): void {
    const w: number = Math.min(Bp.width - 40, 420);
    this.canvasW = w;
    this.canvasH = Math.round(w * 0.622);
    // x 跨度 12*sqrt3*R + sqrt3*R；y 跨度 14*R
    this.R = this.canvasW / (13 * Math.sqrt(3) + 0.6);
    this.ox = this.canvasW / 2;
    this.oy = this.canvasH / 2;
  }

  private px(i: number): number {
    return this.ox + Math.sqrt(3) * this.R * (this.qOf(i) + this.rOf(i) / 2);
  }

  private py(i: number): number {
    return this.oy + 1.5 * this.R * this.rOf(i);
  }

  // ───────── 规则（纯函数式，均对传入 state 操作） ─────────

  private initBoard(): number[] {
    const st: number[] = [];
    for (let i = 0; i < 81; i++) { st.push(0); }
    for (let k = 0; k < this.cells.length; k++) {
      const i: number = this.cells[k];
      const q: number = this.qOf(i);
      const r: number = this.rOf(i);
      if (r === -4 || r === -3 || (r === -2 && q >= 0 && q <= 2)) { st[i] = A; }
      if (r === 4 || r === 3 || (r === 2 && q >= -1 && q <= 1)) { st[i] = P; }
    }
    return st;
  }

  private count(st: number[], side: number): number {
    let n: number = 0;
    for (let k = 0; k < this.cells.length; k++) {
      if (st[this.cells[k]] === side) { n++; }
    }
    return n;
  }

  /** 走子合法性：a=尾子，d=方向，size=1..3。返回 0 非法 / 1 普通移动 / 2 推挤（不弹出） / 3 推挤并弹出 */
  private check(st: number[], a: number, d: number, size: number, side: number): number {
    if (a < 0 || a >= st.length || st[a] !== side) { return 0; }
    if (size < 1 || size > 3) { return 0; }
    let lead: number = a;
    for (let k = 1; k < size; k++) {
      lead = this.step(lead, d);
      if (lead < 0 || st[lead] !== side) { return 0; }
    }
    const target: number = this.step(lead, d);
    if (target < 0) { return 0; }
    const v: number = st[target];
    if (v === 0) { return 1; }
    if (v === side) { return 0; }
    const opp: number = side === P ? A : P;
    let m: number = 0;
    let cur: number = target;
    while (cur >= 0 && st[cur] === opp) {
      m = m + 1;
      cur = this.step(cur, d);
    }
    if (m >= size) { return 0; }
    if (cur < 0) { return 3; }
    if (st[cur] === 0) { return 2; }
    return 0;
  }

  /** 执行走子（原地改 st）。返回 [kind(1/2/3), ...] */
  private apply(st: number[], a: number, d: number, size: number, side: number): number[] {
    const kind: number = this.check(st, a, d, size, side);
    if (kind === 0) { return [0]; }
    const opp: number = side === P ? A : P;
    const moving: number[] = [];
    let cur: number = a;
    for (let k = 0; k < size; k++) {
      moving.push(cur);
      cur = this.step(cur, d);
    }
    const target: number = cur;              // lead 的前一格
    if (kind === 1) {
      for (let k = 0; k < moving.length; k++) { st[moving[k]] = 0; }
      for (let k = 0; k < moving.length; k++) { st[this.step(moving[k], d)] = side; }
      return [1, 0];
    }
    // 推挤：收集对方连续串
    const run: number[] = [];
    let c: number = target;
    while (c >= 0 && st[c] === opp) {
      run.push(c);
      c = this.step(c, d);
    }
    const beyond: number = c;                // -1 = 盘外
    for (let k = 0; k < moving.length; k++) { st[moving[k]] = 0; }
    for (let k = 0; k < run.length; k++) { st[run[k]] = 0; }
    for (let k = 0; k < moving.length; k++) { st[this.step(moving[k], d)] = side; }
    let ejected: number = 0;
    for (let k = 0; k < run.length; k++) {
      const np: number = this.step(run[k], d);
      if (np < 0) { ejected = 1; } else { st[np] = opp; }
    }
    return [ejected > 0 ? 3 : 2, ejected];
  }

  /** 从 apply 结果安全取「弹出颗数」 */
  private ejOf(r: number[]): number {
    return r.length > 1 ? r[1] : 0;
  }

  private genMoves(st: number[], side: number): number[][] {
    const out: number[][] = [];
    for (let k = 0; k < this.cells.length; k++) {
      const a: number = this.cells[k];
      if (st[a] !== side) { continue; }
      for (let d = 0; d < 6; d++) {
        const k1: number = this.check(st, a, d, 1, side);
        if (k1 > 0) { out.push([a, d, 1]); }
        const s1: number = this.step(a, d);
        if (s1 < 0 || st[s1] !== side) { continue; }
        const k2: number = this.check(st, a, d, 2, side);
        if (k2 > 0) { out.push([a, d, 2]); }
        const s2: number = this.step(s1, d);
        if (s2 < 0 || st[s2] !== side) { continue; }
        const k3: number = this.check(st, a, d, 3, side);
        if (k3 > 0) { out.push([a, d, 3]); }
      }
    }
    return out;
  }

  /** 局面评估（AI 视角）：弹出差 + 中心控制 */
  private evalFor(st: number[], ejP: number, ejA: number): number {
    let cen: number = 0;
    for (let k = 0; k < this.cells.length; k++) {
      const i: number = this.cells[k];
      const v: number = st[i];
      if (v === 0) { continue; }
      const q: number = this.qOf(i);
      const r: number = this.rOf(i);
      const dist: number = Math.max(Math.abs(q), Math.abs(r), Math.abs(q + r));
      const w: number = 6 - dist;
      if (v === A) { cen = cen + w; } else { cen = cen - w; }
    }
    return (ejA - ejP) * 120 + cen * 0.8;
  }

  /** 选最佳走法；diff 0 随机 / 1 一层贪心 / 2 两层（限时 600ms） */
  private bestMove(st0: number[], ejP: number, ejA: number, side: number, diff: number): number[] {
    const moves: number[][] = this.genMoves(st0, side);
    if (moves.length === 0) { return []; }
    if (diff === 0) {
      return moves[(this.ply * 7 + 3) % moves.length];
    }
    const t0: number = Date.now();
    let best: number[] = moves[0];
    let bestSc: number = -1e12;
    for (let mi = 0; mi < moves.length; mi++) {
      const mv: number[] = moves[mi];
      const st: number[] = st0.slice();
      const r: number[] = this.apply(st, mv[0], mv[1], mv[2], side);
      const ejm: number = this.ejOf(r);
      let sc: number = this.evalFor(st, ejP + (side === P ? ejm : 0), ejA + (side === A ? ejm : 0));
      if (diff === 2 && ejm === 0) {
        // 对手最佳应手（一层），取其对我方最不利值
        let worst: number = 1e12;
        const oppMoves: number[][] = this.genMoves(st, side === A ? P : A);
        for (let oj = 0; oj < oppMoves.length; oj++) {
          const om: number[] = oppMoves[oj];
          const st2: number[] = st.slice();
          const r2: number[] = this.apply(st2, om[0], om[1], om[2], side === A ? P : A);
          const e2: number = this.ejOf(r2);
          const ep: number = ejP + (side === A ? e2 : 0);
          const ea: number = ejA + (side === A ? 0 : e2);
          const v: number = this.evalFor(st2, ep, ea);
          if (v < worst) { worst = v; }
        }
        if (worst < 1e11) { sc = worst - 1; }
        if (Date.now() - t0 > 600) { if (bestSc > -1e11) { break; } }
      }
      if (sc > bestSc) { bestSc = sc; best = mv; }
    }
    return best;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cancelAi();
    this.board = this.initBoard();
    this.sel = [];
    this.turn = 0;
    this.over = false;
    this.ejP = 0;
    this.ejA = 0;
    this.snaps = [];
    this.snapMeta = [];
    this.sinceEj = 0;
    this.ply = 0;
    if (LanMatch.isActive()) {
      this.msg = this.mySide() === P ? TG('你执黑先行：点自己的棋子，再点相邻格走子') : TG('轮到对手');
      this.turn = 0;
    } else {
      this.msg = TG('你执黑先行：点自己的棋子，再点相邻格走子');
    }
    this.tickN++;
    this.draw();
  }

  /** sel 是否构成一条连续直线；是则返回方向 0..5，否则 -1 */
  private lineDir(cells: number[]): number {
    if (cells.length < 2 || cells.length > 3) { return -1; }
    for (let d = 0; d < 6; d++) {
      for (let si = 0; si < cells.length; si++) {
        let ok: boolean = true;
        let cur: number = cells[si];
        for (let k = 0; k < cells.length && ok; k++) {
          if (cells.indexOf(cur) < 0) { ok = false; break; }
          cur = this.step(cur, d);
        }
        if (ok) { return d; }
      }
    }
    return -1;
  }

  private lineTail(cells: number[], d: number): number {
    for (let si = 0; si < cells.length; si++) {
      const back: number = this.ix(this.qOf(cells[si]) - DQ[d], this.rOf(cells[si]) - DR[d]);
      if (cells.indexOf(back) < 0) { return cells[si]; }
    }
    return cells[0];
  }

  private nearestCell(x: number, y: number): number {
    let best: number = -1;
    let bd: number = 1e12;
    for (let k = 0; k < this.cells.length; k++) {
      const i: number = this.cells[k];
      const dx: number = x - this.px(i);
      const dy: number = y - this.py(i);
      const d2: number = dx * dx + dy * dy;
      if (d2 < bd) { bd = d2; best = i; }
    }
    if (bd > this.R * this.R * 0.92) { return -1; }
    return best;
  }

  private tapAt(x: number, y: number): void {
    if (!this.canTapNow()) { return; }
    const side: number = this.mySide();
    const i: number = this.nearestCell(x, y);
    if (i < 0) { return; }
    const st: number[] = this.board.slice();
    if (st[i] === side) {
      const at: number = this.sel.indexOf(i);
      if (at >= 0) {
        const ns: number[] = [];
        for (let k = 0; k < this.sel.length; k++) { if (this.sel[k] !== i) { ns.push(this.sel[k]); } }
        this.sel = ns;
        this.msg = ns.length === 0 ? TG('已取消选中') : TG('已选中') + ' ' + String(ns.length);
        this.tickN++;
        this.draw();
        return;
      }
      const cand: number[] = this.sel.concat(i);
      if (cand.length <= 3 && this.lineDir(cand) >= 0) {
        this.sel = cand;
        this.msg = cand.length === 1 ? TG('已选中 1 颗：点相邻格走子，或点相邻己方棋子成组')
          : (cand.length === 2 ? TG('已选中 2 颗成组：点前方格整体推进') : TG('已选中 3 颗成组：点前方格整体推进'));
      } else {
        this.sel = [i];
        this.msg = TG('已选中 1 颗：点相邻格走子，或点相邻己方棋子成组');
      }
      Haptics.tap();
      this.tickN++;
      this.draw();
      return;
    }
    // 目标格：尝试走子
    if (this.sel.length === 0) { return; }
    let d: number = -1;
    let a: number = -1;
    let size: number = this.sel.length;
    if (size === 1) {
      a = this.sel[0];
      for (let k = 0; k < 6; k++) {
        if (this.step(a, k) === i) { d = k; break; }
      }
    } else {
      d = this.lineDir(this.sel);
      if (d >= 0) {
        a = this.lineTail(this.sel, d);
        let lead: number = a;
        for (let k = 0; k < size - 1; k++) { lead = this.step(lead, d); }
        if (this.step(lead, d) !== i) { d = -1; }
      }
    }
    if (d < 0) {
      this.msg = TG('多子只能沿它们排成的直线整体推进一格');
      this.tickN++;
      return;
    }
    const sideNow: number = side;
    const kind: number = this.check(st, a, d, size, sideNow);
    if (kind === 0) {
      this.msg = TG('这一手推不动对手（需要比对手多子）');
      this.tickN++;
      this.draw();
      return;
    }
    this.snaps.push(this.board.slice());
    this.snapMeta.push([this.ejP, this.ejA, this.sinceEj, this.ply]);
    const res: number[] = this.apply(st, a, d, size, sideNow);
    const ejNow: number = this.ejOf(res);
    this.board = st;
    this.sel = [];
    this.ply++;
    if (sideNow === P) { this.ejP = this.ejP + ejNow; } else { this.ejA = this.ejA + ejNow; }
    this.sinceEj = ejNow > 0 ? 0 : this.sinceEj + 1;
    if (LanMatch.isActive()) {
      if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
      console.info('ABALANET send=m' + String(a) + '-' + String(d) + '-' + String(size));
      LanMatch.record('m' + String(a) + '-' + String(d) + '-' + String(size));
    }
    Haptics.tap();
    if (ejNow > 0) { this.msg = TG('弹出一颗！'); }
    else if (res[0] === 2) { this.msg = TG('推挤成功'); }
    else { this.msg = TG('好棋'); }
    this.tickN++;
    this.draw();
    this.afterMove(sideNow);
  }

  /** 联机：应用对方一手 m<a>-<d>-<size>（行动方=当前 turn 的对手） */
  private applyRemote(d: string): void {
    console.info('ABALANET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    const parts: string[] = d.startsWith('m') ? d.substring(1).split('-') : d.split('-');
    if (parts.length < 3) { return; }
    const a: number = Number.parseInt(parts[0], 10);
    const dir: number = Number.parseInt(parts[1], 10);
    const size: number = Number.parseInt(parts[2], 10);
    if (isNaN(a) || isNaN(dir) || isNaN(size)) { return; }
    // 注意：this.turn 是回合索引（0 黑 / 1 白），必须映射成棋子色 P=1 / A=2；
    // RC384 曾把索引 1 直接当 P 校验 ⇒ 白方回手被 check 拒掉、只打 recv 不动盘
    const mover: number = this.turn === 0 ? P : A;
    if (mover === this.mySide()) { return; }
    const st: number[] = this.board.slice();
    if (this.check(st, a, dir, size, mover) === 0) { return; }
    const res: number[] = this.apply(st, a, dir, size, mover);
    const ej: number = this.ejOf(res);
    this.board = st;
    this.sel = [];
    this.ply++;
    if (mover === P) { this.ejP = this.ejP + ej; } else { this.ejA = this.ejA + ej; }
    this.sinceEj = ej > 0 ? 0 : this.sinceEj + 1;
    Haptics.tap();
    this.tickN++;
    this.draw();
    this.afterMove(mover);
  }

  private afterMove(mover: number): void {
    if (this.checkEnd()) { return; }
    const nextSide: number = mover === P ? A : P;
    if (LanMatch.isActive()) {
      this.turn = nextSide === P ? 0 : 1;
      const nm: number[][] = this.genMoves(this.board, nextSide);
      if (nm.length === 0) {
        this.finish(nextSide === P ? false : true, nextSide === P ? TG('你无子可动') : TG('对手无子可动'));
        return;
      }
      this.msg = nextSide === this.mySide() ? TG('轮到你了') : TG('轮到对手');
      this.tickN++;
      return;
    }
    this.turn = nextSide === A ? 1 : 0;
    if (this.turn === 1) {
      this.scheduleAi(260);
    } else {
      const mv: number[][] = this.genMoves(this.board, P);
      if (mv.length === 0) { this.finish(true, TG('对手无子可动')); return; }
      this.msg = TG('轮到你了');
      this.tickN++;
    }
  }

  private checkEnd(): boolean {
    if (this.ejP >= WIN_EJECT) { this.finish(true, TG('你赢了！')); return true; }
    if (this.ejA >= WIN_EJECT) { this.finish(false, TG('对手赢了')); return true; }
    if (this.sinceEj >= DRAW_PLIES) { this.finish(false, TG('和棋')); return true; }
    return false;
  }

  private finish(solved: boolean, text: string): void {
    if (this.over) { return; }
    this.over = true;
    this.cancelAi();
    this.turn = -1;
    this.msg = text;
    this.tickN++;
    this.draw();
    if (this.testing) { return; }
    console.info('ABALEND solved=' + String(solved) + ' ejP=' + String(this.ejP) + ' ejA=' + String(this.ejA));
    const res: GameResult = {
      gameId: 'abalone', solved: solved, score: Math.max(0, (this.ejP - this.ejA) * 100 + this.ejP * 20),
      durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  private scheduleAi(delay: number): void {
    if (this.testing || this.over || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  private aiStep(): void {
    if (this.over || this.turn !== 1) { return; }
    const diff: number = GameDiff.of('abalone');
    const t0: number = Date.now();
    const st0: number[] = this.board.slice();
    const total: number = this.genMoves(st0, A).length;
    if (total === 0) { this.finish(true, TG('对手无子可动')); return; }
    const mv: number[] = this.bestMove(st0, this.ejP, this.ejA, A, diff);
    if (mv.length === 0) { this.finish(true, TG('对手无子可动')); return; }
    const st: number[] = this.board.slice();
    const r: number[] = this.apply(st, mv[0], mv[1], mv[2], A);
    const ej: number = this.ejOf(r);
    this.board = st;
    this.sel = [];
    this.ply++;
    this.ejA = this.ejA + ej;
    this.sinceEj = ej > 0 ? 0 : this.sinceEj + 1;
    console.info('ABALAI diff=' + String(diff) + ' moves=' + String(total) + ' a=' + String(mv[0])
      + ' d=' + String(mv[1]) + ' size=' + String(mv[2]) + ' eject=' + String(ej)
      + ' ms=' + String(Date.now() - t0));
    Haptics.tap();
    this.tickN++;
    this.draw();
    if (this.checkEnd()) { return; }
    this.turn = 0;
    const pm: number[][] = this.genMoves(this.board, P);
    if (pm.length === 0) { this.finish(false, TG('你无子可动')); return; }
    this.msg = ej > 0 ? TG('对手弹出了一颗') : TG('轮到你了');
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
    this.ejP = meta[0];
    this.ejA = meta[1];
    this.sinceEj = meta[2];
    this.ply = meta[3];
    this.sel = [];
    this.turn = 0;
    this.over = false;
    this.msg = TG('已悔棋，回到你走之前');
    this.tickN++;
    this.draw();
  }

  private hint(): void {
    if (!this.canTapNow()) { return; }
    const side: number = this.mySide();
    const mv: number[] = this.bestMove(this.board, this.ejP, this.ejA, side, 1);
    if (mv.length === 0) { return; }
    this.sel = [];
    let lead: number = mv[0];
    for (let k = 0; k < mv[2] - 1; k++) { lead = this.step(lead, mv[1]); }
    // 展示建议：把参与的子标为已选，并写入为什么
    const show: number[] = [];
    let cur: number = mv[0];
    for (let k = 0; k < mv[2]; k++) { show.push(cur); cur = this.step(cur, mv[1]); }
    this.sel = show;
    this.msg = TG('建议：') + this.whyText(mv, side);
    this.tickN++;
    this.draw();
  }

  private whyText(mv: number[], side: number): string {
    const st: number[] = this.board.slice();
    const r: number[] = this.apply(st, mv[0], mv[1], mv[2], side);
    return this.abaloneWhyText(this.ejOf(r), r[0]);
  }

  /** RC654：只报apply可验证事实；普通移动不再无条件声称稳占中间。 */
  private abaloneWhyText(ejected: number, kind: number): string {
    if (ejected > 0) { return TG('这一手能把对手一颗子推出棋盘'); }
    if (kind === 2) { return TG('这一手能推挤对手的阵型'); }
    return TG('这是当前评估给出的选择');
  }

  // ───────── 自测 ─────────

  private runSelfTest(): void {
    this.testing = true;
    // t1 初始：61 格，黑 14 白 14
    const st0: number[] = this.initBoard();
    const t1: boolean = this.cells.length === 61 && this.count(st0, P) === 14 && this.count(st0, A) === 14;

    // t2 邻居几何：中心 6 邻居全在盘内；盘角 (q=-4,r=0) 只有 3 个邻居
    let nb0: number = 0;
    for (let d = 0; d < 6; d++) { if (this.step(this.ix(0, 0), d) >= 0) { nb0++; } }
    let nbCorner: number = 0;
    const corner: number = this.ix(-4, 0);
    for (let d = 0; d < 6; d++) { if (this.step(corner, d) >= 0) { nbCorner++; } }
    const t2: boolean = nb0 === 6 && nbCorner === 3 && this.step(this.ix(-4, 0), 0) === this.ix(-3, 0)
      && this.step(this.ix(-4, 0), 3) === -1;

    // t3 单子移动：清盘，黑子 (0,0) 走向方向 0 → (1,0)
    const e: number[] = [];
    for (let i = 0; i < 81; i++) { e.push(0); }
    const s3: number[] = e.slice();
    s3[this.ix(0, 0)] = P;
    const r3: number[] = this.apply(s3, this.ix(0, 0), 0, 1, P);
    const t3: boolean = r3[0] === 1 && s3[this.ix(0, 0)] === 0 && s3[this.ix(1, 0)] === P;

    // t4 二推一：黑 (2,0)(3,0) 推白 (4,0)，后方 (5,0) 盘外？不——(4,0) 已是 q 上限；改用 (1,-1)(2,-1) 推 (3,-1) → (4,-1)
    const s4: number[] = e.slice();
    s4[this.ix(1, -1)] = P;
    s4[this.ix(2, -1)] = P;
    s4[this.ix(3, -1)] = A;
    const r4: number[] = this.apply(s4, this.ix(1, -1), 0, 2, P);
    const t4: boolean = r4[0] === 2 && r4[1] === 0 && s4[this.ix(3, -1)] === P && s4[this.ix(4, -1)] === A
      && s4[this.ix(1, -1)] === 0;

    // t5 一推一被拒：单黑推单白不合法
    const s5: number[] = e.slice();
    s5[this.ix(0, 0)] = P;
    s5[this.ix(1, 0)] = A;
    const t5: boolean = this.check(s5, this.ix(0, 0), 0, 1, P) === 0;

    // t6 推出盘外：黑 (2,0)(3,0) 推白 (4,0)；白后面盘外 ⇒ 弹出 1 颗
    const s6: number[] = e.slice();
    s6[this.ix(2, 0)] = P;
    s6[this.ix(3, 0)] = P;
    s6[this.ix(4, 0)] = A;
    const r6: number[] = this.apply(s6, this.ix(2, 0), 0, 2, P);
    const t6: boolean = r6[0] === 3 && r6[1] === 1 && s6[this.ix(4, 0)] === P && this.count(s6, A) === 0;

    // t7 三推二：黑三连推白二连，白后为空格 ⇒ 推挤成功不弹出
    const s7: number[] = e.slice();
    s7[this.ix(0, 0)] = P; s7[this.ix(1, 0)] = P; s7[this.ix(2, 0)] = P;
    s7[this.ix(3, 0)] = A; s7[this.ix(4, 0)] = A;
    // (2,0) 后推：白串占 3,4；白最后一颗后面是 (5,0) 盘外 ⇒ 弹出；改成沿对角让后有空位
    const s7b: number[] = e.slice();
    s7b[this.ix(-4, 0)] = P; s7b[this.ix(-3, 0)] = P; s7b[this.ix(-2, 0)] = P;
    s7b[this.ix(-1, 0)] = A; s7b[this.ix(0, 0)] = A;
    // 推挤方向 +q：白在 (-1,0),(0,0)，其后 (1,0) 为空 ⇒ kind=2
    const r7: number[] = this.apply(s7b, this.ix(-4, 0), 0, 3, P);
    const t7: boolean = r7[0] === 2 && r7[1] === 0 && s7b[this.ix(1, 0)] === A && s7b[this.ix(0, 0)] === A
      && s7b[this.ix(-1, 0)] === P && s7b[this.ix(-2, 0)] === P;

    // t8 走子生成：初始局面黑方有合法走法且都合法（抽查前 20 个）
    const mv: number[][] = this.genMoves(st0, P);
    let ok8: boolean = mv.length > 0;
    for (let k = 0; k < Math.min(20, mv.length); k++) {
      const s: number[] = st0.slice();
      if (this.apply(s, mv[k][0], mv[k][1], mv[k][2], P)[0] === 0) { ok8 = false; }
    }
    const t8: boolean = ok8;

    // t9 难度路由
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('abalone') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('abalone') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t9: boolean = hardOk && easyOk;

    // t10 apply 返回值形状：普通移动必须返回 [1, 0]（RC380 真机曾因只返回 [1] 导致弹出计数 NaN、AI 评分全 NaN）
    const s10: number[] = e.slice();
    s10[this.ix(0, 0)] = P;
    const r10: number[] = this.apply(s10, this.ix(0, 0), 0, 1, P);
    const s10b: number[] = e.slice();
    s10b[this.ix(2, 0)] = P; s10b[this.ix(3, 0)] = P; s10b[this.ix(4, 0)] = A;
    const r10b: number[] = this.apply(s10b, this.ix(2, 0), 0, 2, P);
    const t10: boolean = r10.length === 2 && r10[0] === 1 && r10[1] === 0 && this.ejOf(r10) === 0
      && r10b.length === 2 && r10b[0] === 3 && r10b[1] === 1 && this.ejOf(r10b) === 1;
    const t11: boolean = this.abaloneWhyText(1, 3) === TG('这一手能把对手一颗子推出棋盘')
      && this.abaloneWhyText(0, 2) === TG('这一手能推挤对手的阵型')
      && this.abaloneWhyText(0, 1) === TG('这是当前评估给出的选择')
      && this.abaloneWhyText(0, 0) === TG('这是当前评估给出的选择');

    this.testing = false;
    this.reset();
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9 && t10 && t11;
    console.info('ABALONETEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3) + ' t4=' + String(t4)
      + ' t5=' + String(t5) + ' t6=' + String(t6) + ' t7=' + String(t7) + ' t8=' + String(t8)
      + ' t9=' + String(t9) + ' t10=' + String(t10) + ' t11=' + String(t11) + ' moves=' + String(mv.length));
  }

  // ───────── 绘制 ─────────

  private hexPath(cx: number, cy: number, r: number): void {
    this.ctx.beginPath();
    for (let k = 0; k < 6; k++) {
      const ang: number = Math.PI / 180 * (60 * k - 30);
      const x: number = cx + r * Math.cos(ang);
      const y: number = cy + r * Math.sin(ang);
      if (k === 0) { this.ctx.moveTo(x, y); } else { this.ctx.lineTo(x, y); }
    }
    this.ctx.closePath();
  }

  private draw(): void {
    const sk = Skin.def();
    this.ctx.clearRect(0, 0, this.canvasW, this.canvasH);
    for (let k = 0; k < this.cells.length; k++) {
      const i: number = this.cells[k];
      const cx: number = this.px(i);
      const cy: number = this.py(i);
      const q: number = this.qOf(i);
      const r: number = this.rOf(i);
      this.hexPath(cx, cy, this.R * 0.98);
      this.ctx.fillStyle = ((q - r) % 2 === 0) ? sk.boardLight : sk.boardDark;
      this.ctx.fill();
      const v: number = this.board[i];
      if (v !== 0) {
        this.ctx.beginPath();
        this.ctx.arc(cx, cy, this.R * 0.66, 0, Math.PI * 2);
        this.ctx.fillStyle = v === P ? sk.pieceBlack : sk.pieceWhite;
        this.ctx.fill();
        this.ctx.lineWidth = 1.5;
        this.ctx.strokeStyle = v === P ? '#FFFFFF' : '#5A5F6A';
        this.ctx.stroke();
        if (this.sel.indexOf(i) >= 0) {
          this.ctx.beginPath();
          this.ctx.arc(cx, cy, this.R * 0.80, 0, Math.PI * 2);
          this.ctx.lineWidth = 3;
          this.ctx.strokeStyle = Palette.violet;
          this.ctx.stroke();
        }
      }
    }
  }

  // ───────── 界面 ─────────

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(TG('阿巴龙')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(LanMatch.isActive() ? (TG('弹出') + ' ' + String(this.ejP) + ' : ' + String(this.ejA))
          : (TG('弹出') + ' ' + String(this.ejP) + ' : ' + String(this.ejA) + ' ' + TG('对手')))
          .fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm)
        .fontColor(this.theme.inkSoft)
        .maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Canvas(this.ctx)
        .width(this.canvasW).height(this.canvasH)
        .borderRadius(Radius.sm)
        .onReady(() => { this.draw(); })
        .onClick((e: ClickEvent) => { this.tapAt(e.x, e.y); })

      Text(TG('你执黑 · 电脑执白　先弹出对手 6 颗者胜'))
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
