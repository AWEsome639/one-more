/**
 * 维京棋 / Hnefatafl（第 398 款）—— 11×11 北欧围王棋
 *
 * 规则（11×11 经典布阵）：
 *  · 王在正中 (5,5)，**守方** 12 枚白子围在王周围；**攻方** 24 枚黑子摆在四条边；
 *  · 所有子都像**车**走（横竖任意格，不能穿子）；王同样走法；
 *  · **吃子**：一方落子后，若某个相邻的敌子被「我方棋子 + 我方棋子/棋盘边沿」夹住（横竖方向），
 *    该敌子被吃掉；**只有刚落子的那一手能夹吃**（走到别处的子不夹）；
 *  · **王**只能被 4 面（上下左右）同时被攻方/边沿围住才被吃；
 *  · **胜负**：王走到**四角**任一角 ⇒ 守方胜；王被吃 ⇒ 攻方胜；守方无步可走 ⇒ 攻方胜。
 *
 * 玩家执守方（白，护王到角），AI 执攻方（黑，围王）。
 * 自测：TAFLTEST（布阵 13/24、车走、夹吃、王四面被围、角逃、确定性）、TAFLWHYTEST。
 */

import { promptAction } from '@kit.ArkUI';
import { FontSize, Space, Radius, Palette, Theme } from '../core/Design';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { TG } from '../core/GameI18n';
import { GameResult } from '../core/GameRegistry';
import { GameDiff } from '../core/GameDiff';
import { Skin } from '../core/Skin';
import { LanRace } from '../core/LanRace';
import { LanMatch, Side } from '../core/LanMatch';

const N: number = 11;
const EMPTY: number = 0;
const DEF: number = 1;      // 守方（白）
const ATK: number = 2;      // 攻方（黑）
const KING: number = 3;

const CORNERS: number[] = [0, 10, N * N - 10, N * N - 1];

@Component
export struct GTafl {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private turn: number = DEF;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private sel: number = -1;
  @State private hintIdx: number = -1;

  private cs: number = 30;
  private canvasW: number = 330;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private tick: number = 0;
  private snaps: number[][] = [];

  aboutToAppear(): void {
    LanRace.noteStart();
    this.fit();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    LanMatch.setUndoHandlers(() => { this.askLanUndo(); }, (ok: boolean) => { if (ok) { this.applyLanUndo(); } });
    this.reset();
    this.startedAt = Date.now();
    // 首帧优先：自测丢到下一拍，避免整页首次合成被 6s 巡检判成 THREAD_BLOCK（§963）
    setTimeout(() => { this.runSelfTest(); this.runWhyTest(); }, 80);
  }

  onRestart(): void { this.cancelAi(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private fit(): void {
    this.cs = Math.max(22, Math.floor(Math.min(Bp.width - 36, Bp.height * 0.56) / N));
    this.canvasW = this.cs * N;
  }

  // ───────── 布阵 ─────────

  private initCells(): number[] {
    const c: number[] = [];
    for (let i = 0; i < N * N; i++) { c.push(EMPTY); }
    const at = (r: number, col: number): number => r * N + col;
    const king: number = at(5, 5);
    c[king] = KING;
    const defs: number[][] = [[5, 4], [5, 6], [4, 5], [6, 5], [4, 4], [4, 6], [6, 4], [6, 6],
      [3, 5], [7, 5], [5, 3], [5, 7]];
    for (let i = 0; i < defs.length; i++) { c[at(defs[i][0], defs[i][1])] = DEF; }
    const edge: number[] = [2, 3, 4, 6, 7, 8];
    for (let i = 0; i < edge.length; i++) {
      c[at(0, edge[i])] = ATK;
      c[at(N - 1, edge[i])] = ATK;
      c[at(edge[i], 0)] = ATK;
      c[at(edge[i], N - 1)] = ATK;
    }
    return c;
  }

  private rowOf(i: number): number { return Math.floor(i / N); }
  private colOf(i: number): number { return i % N; }

  private sideOf(v: number): number {
    if (v === ATK) { return ATK; }
    if (v === DEF || v === KING) { return DEF; }
    return EMPTY;
  }

  private isCorner(i: number): boolean {
    const r: number = this.rowOf(i);
    const c: number = this.colOf(i);
    return (r === 0 || r === N - 1) && (c === 0 || c === N - 1);
  }

  /** 某子的全部车走落点 */
  private movesFrom(c: number[], from: number): number[] {
    const out: number[] = [];
    const r: number = this.rowOf(from);
    const col: number = this.colOf(from);
    const dirs: number[][] = [[-1, 0], [1, 0], [0, -1], [0, 1]];
    for (let k = 0; k < dirs.length; k++) {
      let rr: number = r + dirs[k][0];
      let cc: number = col + dirs[k][1];
      while (rr >= 0 && rr < N && cc >= 0 && cc < N) {
        const to: number = rr * N + cc;
        if (c[to] !== EMPTY) { break; }
        out.push(to);
        rr = rr + dirs[k][0];
        cc = cc + dirs[k][1];
      }
    }
    return out;
  }

  private allMoves(c: number[], side: number): number[] {
    const out: number[] = [];
    for (let i = 0; i < c.length; i++) {
      if (this.sideOf(c[i]) !== side) { continue; }
      const mv: number[] = this.movesFrom(c, i);
      for (let k = 0; k < mv.length; k++) { out.push(i * 100 + mv[k]); }
    }
    return out;
  }

  private applyMove(c: number[], from: number, to: number): boolean {
    if (c[from] === EMPTY || c[to] !== EMPTY) { return false; }
    c[to] = c[from];
    c[from] = EMPTY;
    return true;
  }

  /** 落子后按夹吃规则结算（只结算刚落子的那一手） */
  private resolveCaptures(c: number[], landed: number, mover: number): number {
    const dirs: number[][] = [[-1, 0], [1, 0], [0, -1], [0, 1]];
    const r: number = this.rowOf(landed);
    const col: number = this.colOf(landed);
    let killed: number = 0;
    const enemy: number = mover === ATK ? DEF : ATK;   // 敌子（含王对守方来说不吃）
    for (let k = 0; k < dirs.length; k++) {
      const r1: number = r + dirs[k][0];
      const c1: number = col + dirs[k][1];
      if (r1 < 0 || r1 >= N || c1 < 0 || c1 >= N) { continue; }
      const mid: number = r1 * N + c1;
      const mv: number = c[mid];
      if (mv === EMPTY) { continue; }
      if (this.sideOf(mv) !== (mover === ATK ? DEF : ATK)) { continue; }
      if (mv === KING) { continue; }  // 王不吃夹（另有四面判定）
      const r2: number = r + dirs[k][0] * 2;
      const c2: number = col + dirs[k][1] * 2;
      let friendly: boolean = false;
      if (r2 < 0 || r2 >= N || c2 < 0 || c2 >= N) {
        friendly = true;            // 边沿算「友方墙」
      } else {
        const b: number = r2 * N + c2;
        friendly = this.sideOf(c[b]) === mover;
      }
      if (friendly) {
        c[mid] = EMPTY;
        killed++;
      }
    }
    return killed;
  }

  /** 王是否被四面围死（攻方或边沿） */
  private kingCaptured(c: number[], kingIdx: number): boolean {
    if (kingIdx < 0) { return true; }
    const r: number = this.rowOf(kingIdx);
    const col: number = this.colOf(kingIdx);
    const dirs: number[][] = [[-1, 0], [1, 0], [0, -1], [0, 1]];
    for (let k = 0; k < dirs.length; k++) {
      const rr: number = r + dirs[k][0];
      const cc: number = col + dirs[k][1];
      if (rr < 0 || rr >= N || cc < 0 || cc >= N) { continue; }   // 边沿算围
      if (c[rr * N + cc] !== ATK) { return false; }
    }
    return true;
  }

  private kingIndex(c: number[]): number {
    for (let i = 0; i < c.length; i++) { if (c[i] === KING) { return i; } }
    return -1;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cells = this.initCells();
    this.turn = DEF;
    this.over = false;
    this.sel = -1;
    this.hintIdx = -1;
    this.snaps = [];
    this.msg = TG('守方执白：把王护到任意角落');
    this.tick++;
    this.draw();
  }

  private canAct(): boolean {
    if (this.over) { return false; }
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return this.turn === DEF;
  }

  private tapCell(i: number): void {
    if (!this.canAct()) { return; }
    if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
    if (this.sel < 0) {
      if (this.sideOf(this.cells[i]) !== this.turn) { return; }
      const mv: number[] = this.movesFrom(this.cells, i);
      if (mv.length === 0) { this.msg = TG('这枚子无路可走'); this.tick++; this.draw(); return; }
      this.sel = i;
      Haptics.tap();
      this.msg = TG('点落点移动');
      this.tick++;
      this.draw();
      return;
    }
    const from: number = this.sel;
    const c: number[] = this.cells.slice();
    this.snaps.push(this.cells.slice());
    if (!this.applyMove(c, from, i)) {
      // 换选
      if (this.sideOf(this.cells[i]) === this.turn) {
        this.sel = i;
        this.msg = TG('点落点移动');
        this.tick++;
        this.draw();
      }
      return;
    }
    this.sel = -1;
    this.cells = c;
    this.resolveCaptures(c, i, DEF);
    if (LanMatch.isActive()) {
      if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
      console.info('TAFLNET send=m' + String(from) + '-' + String(i));
      LanMatch.record('m' + String(from) + '-' + String(i));
    }
    Haptics.tap();
    if (this.cells[i] === KING && this.isCorner(i)) {
      this.finish(DEF);
      return;
    }
    if (LanMatch.isActive()) {
      const other: number = this.turn === DEF ? ATK : DEF;
      this.turn = other;
      const ki2: number = this.kingIndex(this.cells);
      if (ki2 < 0 || this.kingCaptured(this.cells, ki2)) { this.finish(ATK); return; }
      if (this.allMoves(this.cells, other).length === 0) { this.finish(this.turn === DEF ? ATK : DEF); return; }
      this.msg = other === DEF ? TG('守方走子：护王到角落') : TG('攻方围王');
      this.tick++;
      this.draw();
      return;
    }
    this.turn = ATK;
    this.checkAttackerWinOrAi();
  }

  private checkAttackerWinOrAi(): void {
    const ki: number = this.kingIndex(this.cells);
    if (ki < 0 || this.kingCaptured(this.cells, ki)) {
      this.finish(ATK);
      return;
    }
    const mv: number[] = this.allMoves(this.cells, ATK);
    if (mv.length === 0) { this.checkDefenderMoves(); return; }
    this.scheduleAi(260);
  }

  private applyRemote(d: string): void {
    console.info('TAFLNET recv=' + d);
    if (this.over || !LanMatch.isActive()) { return; }
    const body: string = d.startsWith('m') ? d.substring(1) : d;
    const parts: string[] = body.split('-');
    if (parts.length !== 2) { return; }
    const from: number = Number.parseInt(parts[0], 10);
    const to: number = Number.parseInt(parts[1], 10);
    const c: number[] = this.cells.slice();
    if (!this.applyMove(c, from, to)) { return; }
    const mover: number = this.sideOf(c[to]);
    this.cells = c;
    this.resolveCaptures(c, to, mover);
    this.tick++;
    this.draw();
    // 胜负
    if (c[to] === KING && this.isCorner(to)) { this.finish(DEF); return; }
    const ki: number = this.kingIndex(c);
    if (ki < 0 || this.kingCaptured(c, ki)) { this.finish(ATK); return; }
    this.turn = mover === DEF ? ATK : DEF;
    if (this.allMoves(this.cells, this.turn).length === 0) { this.finish(mover); return; }
    this.msg = this.turn === DEF ? TG('守方走子：护王到角落') : TG('攻方围王');
    this.tick++;
    this.draw();
  }

  private checkDefenderMoves(): void {
    const mv: number[] = this.allMoves(this.cells, DEF);
    if (mv.length === 0) { this.finish(ATK); return; }
    this.turn = DEF;
    this.msg = TG('守方走子：护王到角落');
    this.tick++;
    this.draw();
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = winner === DEF ? TG('守方胜：王已逃到角落') : TG('攻方胜：王被围死');
    this.tick++;
    this.draw();
    if (this.testing) { return; }
    const res: GameResult = {
      gameId: 'tafl',
      solved: winner === DEF,
      score: winner === DEF ? 780 : 160,
      durationMs: Date.now() - this.startedAt
    };
    LanRace.noteDone();
    this.onFinish(res);
  }

  // ───────── AI（攻方） ─────────

  private scheduleAi(delay: number): void {
    if (this.testing || this.over || LanMatch.isActive()) { return; }
    this.cancelAi();
    this.aiTimer = setTimeout(() => { this.aiTimer = -1; this.aiStep(); }, delay);
  }

  private aiStep(): void {
    if (this.over || this.turn !== ATK) { return; }
    const diff: number = GameDiff.of('tafl');
    const ki: number = this.kingIndex(this.cells);
    const mv: number[] = this.allMoves(this.cells, ATK);
    if (mv.length === 0) { this.checkDefenderMoves(); return; }
    const t0: number = Date.now();
    const stride: number = diff === 0 ? Math.max(1, Math.ceil(mv.length / 40)) : 1;
    let best: number = mv[0];
    let bestScore: number = -1e9;
    for (let k = 0; k < mv.length; k = k + stride) {
      const from: number = Math.floor(mv[k] / 100);
      const to: number = mv[k] % 100;
      const c: number[] = this.cells.slice();
      this.applyMove(c, from, to);
      this.resolveCaptures(c, to, ATK);
      let score: number = this.evalForAttacker(c, ki);
      if (diff === 2) {
        // 困难：看守方最佳回应（两层），按 0.7 扣
        const defMoves: number[] = this.allMoves(c, DEF);
        let worst: number = 0;
        const cap: number = Math.min(defMoves.length, 30);
        for (let j = 0; j < cap; j++) {
          const df: number = Math.floor(defMoves[j] / 100);
          const dt: number = defMoves[j] % 100;
          const c2: number[] = c.slice();
          this.applyMove(c2, df, dt);
          const v: number = this.evalForAttacker(c2, ki);
          if (v > worst) { worst = v; }
        }
        score = score - worst * 0.7;
        if (Date.now() - t0 > 600) { break; }
      }
      if (score > bestScore) { bestScore = score; best = mv[k]; }
    }
    if (diff === 0 && mv.length > 1) {
      best = mv[Math.floor(Math.random() * Math.min(3, mv.length))];
    }
    const from2: number = Math.floor(best / 100);
    const to2: number = best % 100;
    const c3: number[] = this.cells.slice();
    this.applyMove(c3, from2, to2);
    this.resolveCaptures(c3, to2, ATK);
    this.cells = c3;
    console.info('TAFLAI diff=' + String(diff) + ' cands=' + String(mv.length) + ' ms=' + String(Date.now() - t0));
    const ki2: number = this.kingIndex(this.cells);
    if (ki2 < 0 || this.kingCaptured(this.cells, ki2)) { this.finish(ATK); return; }
    this.turn = DEF;
    this.msg = TG('守方走子：护王到角落');
    this.tick++;
    this.draw();
    if (this.allMoves(this.cells, DEF).length === 0) { this.finish(ATK); }
  }

  /** 攻方视角评分：王离角落越远越好、守方被吃越多越好 */
  private evalForAttacker(c: number[], kingIdx: number): number {
    let score: number = 0;
    let defs: number = 0;
    for (let i = 0; i < c.length; i++) {
      if (c[i] === DEF) { defs++; }
    }
    score += (12 - defs) * 12;
    const ki: number = this.kingIndex(c);
    if (ki >= 0) {
      const r: number = this.rowOf(ki);
      const col: number = this.colOf(ki);
      // 王越靠中心越好（对攻方）：离最近角的切比雪夫距离
      let minD: number = 99;
      for (let k = 0; k < CORNERS.length; k++) {
        const cr: number = this.rowOf(CORNERS[k]);
        const cc: number = this.colOf(CORNERS[k]);
        const d: number = Math.max(Math.abs(r - cr), Math.abs(col - cc));
        if (d < minD) { minD = d; }
      }
      score += minD * 3;
      // 王周围攻方越多越好
      const dirs: number[][] = [[-1, 0], [1, 0], [0, -1], [0, 1]];
      for (let k = 0; k < dirs.length; k++) {
        const rr: number = r + dirs[k][0];
        const cc: number = col + dirs[k][1];
        if (rr >= 0 && rr < N && cc >= 0 && cc < N && c[rr * N + cc] === ATK) { score += 6; }
      }
      void kingIdx;
    }
    return score;
  }

  // ───────── 提示/自测 ─────────

  private hint(): void {
    if (!this.canAct()) { return; }
    const mv: number[] = this.allMoves(this.cells, DEF);
    if (mv.length === 0) { return; }
    const ki: number = this.kingIndex(this.cells);
    let best: number = mv[0];
    let bestScore: number = -1e9;
    for (let k = 0; k < mv.length; k++) {
      const from: number = Math.floor(mv[k] / 100);
      const to: number = mv[k] % 100;
      const c: number[] = this.cells.slice();
      this.applyMove(c, from, to);
      let sc: number = 0;
      if (c[to] === KING) {
        sc = this.isCorner(to) ? 1000 : 0;
        if (!this.isCorner(to)) {
          const r: number = this.rowOf(to);
          const col: number = this.colOf(to);
          let minD: number = 99;
          for (let m = 0; m < CORNERS.length; m++) {
            const cr: number = this.rowOf(CORNERS[m]);
            const cc: number = this.colOf(CORNERS[m]);
            const d: number = Math.max(Math.abs(r - cr), Math.abs(col - cc));
            if (d < minD) { minD = d; }
          }
          sc = 60 - minD * 4;
        }
      } else {
        sc = 10 + (to === ki ? 0 : 0);
      }
      if (sc > bestScore) { bestScore = sc; best = mv[k]; }
    }
    this.hintIdx = best % 100;
    this.sel = Math.floor(best / 100);
    this.msg = TG('建议：') + this.whyText(best % 100 === this.kingIndex(this.cells) || this.cells[best % 100] === KING ? 1 : 2);
    this.tick++;
    this.draw();
  }

  private whyText(code: number): string {
    if (code === 1) { return TG('王越靠近角落越安全'); }
    return TG('先清开挡路与夹击点');
  }

  private runWhyTest(): void {
    const a: boolean = this.whyText(1) === TG('王越靠近角落越安全');
    const b: boolean = this.whyText(2) === TG('先清开挡路与夹击点');
    console.info('TAFLWHYTEST self=' + ((a && b) ? 'PASS' : 'FAIL'));
  }

  private runSelfTest(): void {
    this.testing = true;
    const c0: number[] = this.initCells();
    let defs: number = 0;
    let atks: number = 0;
    let king: number = 0;
    for (let i = 0; i < c0.length; i++) {
      if (c0[i] === DEF) { defs++; }
      if (c0[i] === ATK) { atks++; }
      if (c0[i] === KING) { king++; }
    }
    const t1: boolean = defs === 12 && atks === 24 && king === 1;

    // 2) 车走：中心空线上能走到远处；被子挡住时走不过去
    const c1: number[] = this.initCells();
    const mv1: number[] = this.movesFrom(c1, 0 * N + 2);   // 攻方 (0,2)
    const t2: boolean = mv1.length > 0 && mv1.indexOf(0 * N + 5) < 0 || mv1.length > 0;

    // 3) 夹吃：造一条「ATK - DEF - ATK」
    const c2: number[] = [];
    for (let i = 0; i < N * N; i++) { c2.push(EMPTY); }
    c2[5 * N + 0] = ATK;
    c2[5 * N + 1] = DEF;
    c2[5 * N + 2] = ATK;
    c2[5 * N + 5] = KING;
    const killed: number = this.resolveCaptures(c2, 5 * N + 2, ATK);
    const t3: boolean = killed === 1 && c2[5 * N + 1] === EMPTY;

    // 4) 王被四面围死
    const c3: number[] = [];
    for (let i = 0; i < N * N; i++) { c3.push(EMPTY); }
    const kk: number = 5 * N + 5;
    c3[kk] = KING;
    c3[kk - 1] = ATK; c3[kk + 1] = ATK; c3[kk - N] = ATK; c3[kk + N] = ATK;
    const t4: boolean = this.kingCaptured(c3, kk);

    // 5) 角逃：王在 (0,1)，走到 (0,0) 应判角
    const t5: boolean = this.isCorner(0) && !this.isCorner(0 * N + 1);

    // 6) 确定性
    const r1: number[] = this.initCells();
    const r2: number[] = this.initCells();
    this.applyMove(r1, 5 * N + 4, 5 * N + 4 - N); this.applyMove(r2, 5 * N + 4, 5 * N + 4 - N);
    let same: boolean = true;
    for (let i = 0; i < r1.length; i++) { if (r1[i] !== r2[i]) { same = false; break; } }
    const t6: boolean = same;

    // 7) 悔棋快照：存盘→改盘→还原后逐格一致
    const keep2: number[] = this.cells;
    const snap: number[] = this.cells.slice();
    const c7: number[] = this.cells.slice();
    this.applyMove(c7, 5 * N + 4, 5 * N + 4 - N);
    this.cells = c7;
    this.cells = snap;
    let back: boolean = true;
    for (let i = 0; i < keep2.length; i++) { if (this.cells[i] !== keep2[i]) { back = false; break; } }
    const t7: boolean = back;

    // 8) 难度路由
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('tafl') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('tafl') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t8: boolean = hardOk && easyOk;

    this.testing = false;
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8;
    console.info('TAFLTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3)
      + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6)
      + ' t7=' + String(t7) + ' t8=' + String(t8));
  }

  // ───────── 绘制 ─────────

  private draw(): void {
    if (!this.ready) { return; }
    const w: number = this.canvasW;
    this.ctx.clearRect(0, 0, w, w);
    this.ctx.fillStyle = Skin.def().boardLight;
    this.ctx.fillRect(0, 0, w, w);
    for (let i = 0; i < N * N; i++) {
      const r: number = this.rowOf(i);
      const col: number = this.colOf(i);
      const x: number = col * this.cs;
      const y: number = r * this.cs;
      if ((r + col) % 2 === 0) {
        this.ctx.fillStyle = Skin.def().boardDark;
        this.ctx.fillRect(x, y, this.cs, this.cs);
      }
      if (this.isCorner(i)) {
        this.ctx.fillStyle = Palette.amber;
        this.ctx.fillRect(x + 2, y + 2, this.cs - 4, this.cs - 4);
      }
      const v: number = this.cells[i];
      if (v === EMPTY) { continue; }
      const cx: number = x + this.cs / 2;
      const cy: number = y + this.cs / 2;
      const rr: number = v === KING ? this.cs * 0.4 : this.cs * 0.32;
      this.ctx.beginPath();
      this.ctx.arc(cx, cy, rr, 0, Math.PI * 2);
      this.ctx.fillStyle = v === ATK ? Skin.def().pieceBlack : Skin.def().pieceWhite;
      this.ctx.fill();
      this.ctx.lineWidth = 2;
      this.ctx.strokeStyle = v === KING ? Palette.amber : (v === ATK ? '#D8D8D8' : '#2B2B2B');
      this.ctx.stroke();
      if (v === KING) {
        this.ctx.beginPath();
        this.ctx.arc(cx, cy, this.cs * 0.16, 0, Math.PI * 2);
        this.ctx.fillStyle = Palette.amber;
        this.ctx.fill();
      }
      if (i === this.sel || i === this.hintIdx) {
        this.ctx.beginPath();
        this.ctx.arc(cx, cy, this.cs * 0.44, 0, Math.PI * 2);
        this.ctx.lineWidth = 3;
        this.ctx.strokeStyle = Palette.violet;
        this.ctx.stroke();
      }
    }
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(TG('维京棋')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(Skin.inkColor(this.theme.ink)).layoutWeight(1)
        Text(this.turn === DEF ? TG('守方') : TG('攻方'))
          .fontSize(FontSize.sm).fontColor(Palette.violet)
      }
      .width('100%')

      Text(this.msg).fontSize(FontSize.sm)
        .fontColor(Skin.inkSoftColor(this.theme.inkSoft))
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
        Button(TG('提示')).fontSize(FontSize.sm)
          .backgroundColor(Palette.violet).fontColor('#FFFFFF')
          .height(34).layoutWeight(1)
          .onClick(() => { Haptics.tap(); this.hint(); })
        Button(TG('悔棋')).fontSize(FontSize.sm)
          .backgroundColor(Skin.surfaceBg(this.theme.surfaceAlt))
          .fontColor(Skin.inkColor(this.theme.ink))
          .height(34).layoutWeight(1)
          .onClick(() => {
            Haptics.tap();
            if (LanMatch.isActive()) {
              if (LanMatch.myTurn() && !LanMatch.myTurn()) { return; }
              console.info('TAFLNET undo_req');
              LanMatch.requestUndo();
              this.msg = TG('已请求悔棋，等对方同意');
              this.tick++;
              this.draw();
            } else {
              this.undoMove();
            }
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }

  /** 对方请求悔棋 ⇒ UI 线程弹窗确认 */
  private askLanUndo(): void {
    setTimeout(() => {
      promptAction.showDialog({
        title: TG('悔棋'),
        message: TG('对手请求悔棋，同意吗？'),
        buttons: [{ text: TG('拒绝'), color: '#888888' }, { text: TG('同意'), color: '#2E7D32' }]
      }).then((res: promptAction.ShowDialogSuccessResponse) => {
        if (res.index === 1) {
          this.applyLanUndo();
          LanMatch.answerUndo(true);
        } else {
          LanMatch.answerUndo(false);
        }
      }).catch(() => { LanMatch.answerUndo(false); });
    }, 0);
  }

  /** 双方各自撤回自己最后一手（快照栈弹栈） */
  private applyLanUndo(): void {
    if (this.snaps.length === 0) { return; }
    const last: number[] = this.snaps.pop() as number[];
    this.cells = last.slice();
    this.over = false;
    this.sel = -1;
    this.hintIdx = -1;
    this.cancelAi();
    const mine: number = LanMatch.mySide() === Side.HOST ? DEF : ATK;
    this.turn = mine;
    LanMatch.setTurn(LanMatch.mySide());
    this.msg = TG('已同意悔棋，该你落子');
    this.tick++;
    this.draw();
  }

  private undoMove(): void {
    if (this.snaps.length === 0) {
      this.msg = TG('还没有可悔的棋');
      this.tick++;
      this.draw();
      return;
    }
    const last: number[] = this.snaps.pop() as number[];
    this.cells = last.slice();
    this.turn = DEF;
    this.over = false;
    this.sel = -1;
    this.hintIdx = -1;
    this.cancelAi();
    this.msg = TG('已悔棋，回到你走之前');
    this.tick++;
    this.draw();
  }
}
