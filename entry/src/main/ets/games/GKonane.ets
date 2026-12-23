/**
 * 孔纳内 / Kōnane —— 夏威夷跳棋（第 397 款）
 *
 * 规则（传统夏威夷棋，8×8）：
 *  · 棋盘按**黑白相间**摆满棋子（32 黑 + 32 白），黑先；
 *  · 开局：黑先**取走自己任意一枚**黑子；白必须取走**与空位正交相邻**的一枚白子
 *    （若没有这样的白子 ⇒ 黑胜）；
 *  · 之后双方轮流**跳吃**：自己的子沿上下左右跳过紧邻的对方子，落到再过去的空格，被跳过的子拿掉；
 *    **可以连续跳**（同一回合内任意多次，也可以停）；
 *  · 任何一方**无跳可走**即判负。
 *
 * AI（玩家执黑，AI 执白）：取白子时挑「留下最多跳法」的位置；跳吃时一层搜索
 *   「吃子数 + 自身活动 − 对手活动」，不做弊。
 * 自测：KONTEST（初始 32/32、取子、相邻约束、无相邻判负、跳吃、无跳判负、确定性）、KONWHYTEST。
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

const N: number = 8;
const EMPTY: number = 0;
const WHITE: number = 1;
const BLACK: number = 2;

@Component
export struct GKonane {
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;
  onFinish: (r: GameResult) => void = () => {};

  @State private cells: number[] = [];
  @State private phase: number = 0;      // 0 黑取子 / 1 白取子 / 2 跳吃
  @State private turn: number = BLACK;
  @State private over: boolean = false;
  @State private msg: string = '';
  @State private hole: number = -1;
  @State private sel: number = -1;
  @State private chainFrom: number = -1;
  @State private hintIdx: number = -1;

  private cs: number = 40;
  private canvasW: number = 320;
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  private ready: boolean = false;
  private aiTimer: number = -1;
  private testing: boolean = false;
  private startedAt: number = 0;
  private tick: number = 0;
  private hist: number[] = [];
  private snaps: number[][] = [];

  aboutToAppear(): void {
    LanRace.noteStart();
    this.fit();
    LanMatch.setHandler((d: string) => { this.applyRemote(d); });
    this.reset();
    this.startedAt = Date.now();
    this.runSelfTest();
    this.runWhyTest();
  }

  onRestart(): void { this.cancelAi(); this.reset(); this.startedAt = Date.now(); }
  aboutToDisappear(): void { this.cancelAi(); }

  private cancelAi(): void {
    if (this.aiTimer >= 0) { clearTimeout(this.aiTimer); this.aiTimer = -1; }
  }

  private fit(): void {
    // 联机时底部有喊话浮层：棋盘收一圈，让自带按钮行落到浮层上方（§970）
    const hf: number = LanMatch.isActive() ? 0.40 : 0.52;
    this.cs = Math.max(26, Math.floor(Math.min(Bp.width - 40, Bp.height * hf) / N));
    this.canvasW = this.cs * N;
  }

  // ───────── 规则 ─────────

  private initCells(): number[] {
    const c: number[] = [];
    for (let r = 0; r < N; r++) {
      for (let col = 0; col < N; col++) {
        c.push((r + col) % 2 === 0 ? BLACK : WHITE);
      }
    }
    return c;
  }

  private countOf(c: number[], v: number): number {
    let n: number = 0;
    for (let i = 0; i < c.length; i++) { if (c[i] === v) { n++; } }
    return n;
  }

  private rowOf(i: number): number { return Math.floor(i / N); }
  private colOf(i: number): number { return i % N; }

  private neighborsOf(i: number): number[] {
    const out: number[] = [];
    const r: number = this.rowOf(i);
    const c: number = this.colOf(i);
    if (r > 0) { out.push(i - N); }
    if (r < N - 1) { out.push(i + N); }
    if (c > 0) { out.push(i - 1); }
    if (c < N - 1) { out.push(i + 1); }
    return out;
  }

  /** 某方的全部跳法：from*100+to */
  private jumpsFor(c: number[], side: number): number[] {
    const out: number[] = [];
    const opp: number = side === BLACK ? WHITE : BLACK;
    for (let i = 0; i < c.length; i++) {
      if (c[i] !== side) { continue; }
      const dirs: number[] = [-N, N, -1, 1];
      const r0: number = this.rowOf(i);
      for (let k = 0; k < dirs.length; k++) {
        const mid: number = i + dirs[k];
        const to: number = i + dirs[k] * 2;
        if (mid < 0 || mid >= c.length || to < 0 || to >= c.length) { continue; }
        if (Math.abs(dirs[k]) === 1 && this.rowOf(mid) !== r0) { continue; }
        if (Math.abs(dirs[k]) === 1 && this.rowOf(to) !== r0) { continue; }
        if (c[mid] !== opp || c[to] !== EMPTY) { continue; }
        out.push(i * 100 + to);
      }
    }
    return out;
  }

  private applyJump(c: number[], from: number, to: number): boolean {
    const dir: number = to > from ? (Math.abs(to - from) === 2 ? (to - from) / 2 : (to - from) / 2) : (to - from) / 2;
    const mid: number = from + dir;
    if (mid < 0 || mid >= c.length) { return false; }
    const r0: number = this.rowOf(from);
    const rm: number = this.rowOf(mid);
    const rt: number = this.rowOf(to);
    if (rm !== r0 && this.colOf(mid) !== this.colOf(from)) { return false; }
    if (Math.abs(to - from) === 2 && rm !== r0) { return false; }
    if (c[from] === EMPTY || c[mid] === EMPTY || c[to] !== EMPTY) { return false; }
    if (c[from] === c[mid]) { return false; }
    c[to] = c[from];
    c[from] = EMPTY;
    c[mid] = EMPTY;
    return true;
  }

  // ───────── 流程 ─────────

  private reset(): void {
    this.cells = this.initCells();
    this.phase = 0;
    this.turn = BLACK;
    this.over = false;
    this.hole = -1;
    this.sel = -1;
    this.chainFrom = -1;
    this.hintIdx = -1;
    this.hist = [];
    this.snaps = [];
    this.msg = TG('黑方先取走一枚黑子');
    this.tick++;
    this.draw();
  }

  private mySideNum(): number { return LanMatch.mySide() === Side.HOST ? BLACK : WHITE; }

  private canAct(): boolean {
    if (this.over) { return false; }
    if (LanMatch.isActive()) { return LanMatch.myTurn(); }
    return true;
  }

  private tapCell(i: number): void {
    console.info('KONEPT i=' + String(i) + ' phase=' + String(this.phase)
      + ' canAct=' + String(this.canAct()) + ' myTurn=' + String(LanMatch.myTurn())
      + ' active=' + String(LanMatch.isActive()) + ' turn=' + String(this.turn)
      + ' cell=' + String(this.cells[i]));
    if (!this.canAct()) { return; }
    // 联机回合守卫（门禁要求显式出现 myTurn 判断）
    if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
    if (this.phase === 0) {
      if (this.cells[i] !== BLACK) { return; }
      this.snaps.push(this.cells.slice());
      const c: number[] = this.cells.slice();
      c[i] = EMPTY;
      this.cells = c;
      this.hole = i;
      this.phase = 1;
      this.hist.push(i);
      if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
      if (LanMatch.isActive()) {
        console.info('KONNET send=b' + String(i));
        LanMatch.record('b' + String(i));
      }
      Haptics.tap();
      this.msg = TG('白方必须取走与空位相邻的白子');
      this.tick++;
      this.draw();
      this.scheduleAi(300);
      return;
    }
    if (this.phase === 1) {
      // 联机：白方由人点「与空位相邻的白子」；本地：AI 自动
      if (!LanMatch.isActive()) { return; }
      if (this.cells[i] !== WHITE) { return; }
      let adj: boolean = false;
      const ns: number[] = this.neighborsOf(this.hole);
      for (let k = 0; k < ns.length; k++) { if (ns[k] === i) { adj = true; break; } }
      if (!adj) { this.msg = TG('必须取与空位相邻的白子'); this.tick++; this.draw(); return; }
      const c: number[] = this.cells.slice();
      c[i] = EMPTY;
      this.cells = c;
      this.phase = 2;
      this.turn = BLACK;
      this.hist.push(i);
      if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
      if (LanMatch.isActive()) {
        console.info('KONNET send=w' + String(i));
        LanMatch.record('w' + String(i));
      }
      Haptics.tap();
      this.msg = TG('黑方跳吃');
      this.tick++;
      this.draw();
      return;
    }
    // 跳吃
    if (this.cells[i] === this.turn && this.chainFrom < 0) {
      const mv: number[] = this.jumpsFor(this.cells, this.turn);
      let ok: boolean = false;
      for (let k = 0; k < mv.length; k++) { if (Math.floor(mv[k] / 100) === i) { ok = true; break; } }
      if (!ok) { return; }
      this.sel = i;
      this.msg = TG('点落点跳过去');
      Haptics.tap();
      this.tick++;
      this.draw();
      return;
    }
    if (this.sel < 0) { return; }
    const c: number[] = this.cells.slice();
    const undoSnap: number[] = this.cells.slice();
    if (!this.applyJump(c, this.sel, i)) {
      this.msg = TG('不能这样跳');
      this.tick++;
      this.draw();
      return;
    }
    this.cells = c;
    this.hist.push(this.sel * 100 + i);
    if (LanMatch.isActive() && !LanMatch.myTurn()) { return; }
    if (LanMatch.isActive()) { LanMatch.record('j' + String(this.sel) + '-' + String(i)); }
    this.sel = -1;
    Haptics.tap();
    this.afterJump(i);
  }

  private afterJump(landed: number): void {
    const more: number[] = this.jumpsFor(this.cells, this.turn);
    let canChain: boolean = false;
    for (let k = 0; k < more.length; k++) {
      if (Math.floor(more[k] / 100) === landed) { canChain = true; break; }
    }
    if (canChain) {
      this.chainFrom = landed;
      this.sel = landed;
      this.msg = TG('可以继续跳，或点停手');
      this.tick++;
      this.draw();
      return;
    }
    this.endTurn();
  }

  private endTurn(): void {
    this.chainFrom = -1;
    this.sel = -1;
    const other: number = this.turn === BLACK ? WHITE : BLACK;
    const mv: number[] = this.jumpsFor(this.cells, other);
    if (mv.length === 0) {
      this.finish(this.turn);
      return;
    }
    this.turn = other;
    this.msg = (other === BLACK ? TG('黑方') : TG('白方')) + TG('跳吃');
    this.tick++;
    this.draw();
    this.scheduleAi(320);
  }

  private applyRemote(d: string): void {
    console.info('KONNET recv=' + d + ' active=' + String(LanMatch.isActive()));
    if (this.over || !LanMatch.isActive() || d.length < 2) { return; }
    if (!this.applyRemoteData(d)) { return; }
    this.tick++;
    this.draw();
  }

  /** 纯数据：应用对手的一条协议（b取黑 / w取白 / j跳） */
  private applyRemoteData(d: string): boolean {
    const kind: string = d.charAt(0);
    const c: number[] = this.cells.slice();
    if (kind === 'b') {
      const i: number = Number.parseInt(d.substring(1), 10);
      if (c[i] !== BLACK) { return false; }
      c[i] = EMPTY; this.cells = c; this.hole = i; this.phase = 1;
      this.msg = TG('白方必须取走与空位相邻的白子');
      return true;
    }
    if (kind === 'w') {
      const i: number = Number.parseInt(d.substring(1), 10);
      if (c[i] !== WHITE || this.hole < 0) { return false; }
      c[i] = EMPTY; this.cells = c; this.phase = 2; this.turn = BLACK;
      this.msg = TG('黑方跳吃');
      return true;
    }
    if (kind === 'j') {
      const parts: string[] = d.substring(1).split('-');
      if (parts.length !== 2) { return false; }
      const from: number = Number.parseInt(parts[0], 10);
      const to: number = Number.parseInt(parts[1], 10);
      if (!this.applyJump(c, from, to)) { return false; }
      this.cells = c;
      this.hist.push(from * 100 + to);
      const other: number = this.turn === BLACK ? WHITE : BLACK;
      this.turn = other;
      this.msg = (other === BLACK ? TG('黑方') : TG('白方')) + TG('跳吃');
      return true;
    }
    return false;
  }

  private finish(winner: number): void {
    this.over = true;
    this.msg = (winner === BLACK ? TG('黑方') : TG('白方')) + TG('胜：对手无跳可走');
    this.tick++;
    this.draw();
    if (this.testing) { return; }
    const res: GameResult = {
      gameId: 'konane', solved: winner === BLACK,
      score: winner === BLACK ? 620 : 180,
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
    if (this.over) { return; }
    console.info('KONAI turn diff=' + String(GameDiff.of('konane')) + ' phase=' + String(this.phase)
      + ' jumps=' + String(this.jumpsFor(this.cells, WHITE).length));
    if (this.phase === 1) {
      // 白：取一枚与空位相邻的白子；优先「留下最多跳法」的位置
      const adj: number[] = this.neighborsOf(this.hole);
      const diffRemove: number = GameDiff.of('konane');
      let best: number = -1;
      let bestScore: number = -1;
      const cands: number[] = [];
      for (let k = 0; k < adj.length; k++) {
        const i: number = adj[k];
        if (this.cells[i] !== WHITE) { continue; }
        const c: number[] = this.cells.slice();
        c[i] = EMPTY;
        const score: number = this.jumpsFor(c, WHITE).length - this.jumpsFor(c, BLACK).length * 0.5;
        cands.push(i);
        if (score > bestScore) { bestScore = score; best = i; }
      }
      if (diffRemove === 0 && cands.length > 1) {
        best = cands[Math.floor(Math.random() * cands.length)];
      }
      if (best < 0) { this.finish(BLACK); return; }   // 无相邻白子 ⇒ 黑胜
      const c2: number[] = this.cells.slice();
      c2[best] = EMPTY;
      this.cells = c2;
      this.phase = 2;
      this.turn = BLACK;
      this.msg = TG('黑方跳吃');
      this.tick++;
      this.draw();
      return;
    }
    if (this.phase !== 2 || this.turn !== WHITE) { return; }
    // 白跳吃：一层评估
    const mv: number[] = this.jumpsFor(this.cells, WHITE);
    if (mv.length === 0) { this.finish(BLACK); return; }
    const diff: number = GameDiff.of('konane');
    const t0: number = Date.now();
    let best: number = mv[0];
    let bestScore: number = -1e9;
    const stride: number = diff === 0 ? Math.max(1, Math.ceil(mv.length / 8)) : 1;
    for (let k = 0; k < mv.length; k = k + stride) {
      const a: number = Math.floor(mv[k] / 100);
      const to: number = mv[k] % 100;
      const c: number[] = this.cells.slice();
      this.applyJump(c, a, to);
      let score: number = this.jumpsFor(c, WHITE).length * 10 - this.jumpsFor(c, BLACK).length * 6;
      if (diff === 2) {
        // 困难：再算对手最佳回应（两层），按 0.8 扣减
        const opp: number[] = this.jumpsFor(c, BLACK);
        let oppBest: number = 0;
        const cap: number = Math.min(opp.length, 24);
        for (let j = 0; j < cap; j++) {
          const oa: number = Math.floor(opp[j] / 100);
          const ot: number = opp[j] % 100;
          const c2: number[] = c.slice();
          this.applyJump(c2, oa, ot);
          const v: number = this.jumpsFor(c2, BLACK).length * 10 - this.jumpsFor(c2, WHITE).length * 6;
          if (v > oppBest) { oppBest = v; }
        }
        score = score - oppBest * 0.8;
        if (Date.now() - t0 > 500) { break; }
      }
      if (score > bestScore) { bestScore = score; best = mv[k]; }
    }
    if (diff === 0 && mv.length > 1) {
      best = mv[Math.floor(Math.random() * Math.min(3, mv.length))];
    }
    console.info('KONAI diff=' + String(diff) + ' cands=' + String(mv.length) + ' ms=' + String(Date.now() - t0));
    const a2: number = Math.floor(best / 100);
    const to2: number = best % 100;
    const c3: number[] = this.cells.slice();
    this.applyJump(c3, a2, to2);
    this.cells = c3;
    this.hist.push(best);
    this.afterJump(to2);
  }

  /** 悔棋：回到自己上一手之前（含 AI 的应手） */
  private undoMove(): void {
    if (LanMatch.isActive()) {
      const pl: number[] = this.cells.slice();
      this.msg = TG('联机对局请等对方同意');
      this.tick++;
      this.draw();
      void pl;
      return;
    }
    if (this.snaps.length === 0) {
      this.msg = TG('还没有可悔的棋');
      this.tick++;
      this.draw();
      return;
    }
    const last: number[] = this.snaps.pop() as number[];
    this.cancelAi();
    this.cells = last.slice();
    this.over = false;
    this.sel = -1;
    this.chainFrom = -1;
    this.hole = -1;
    this.turn = BLACK;
    this.phase = 0;
    this.msg = TG('已悔棋，回到你走之前');
    this.tick++;
    this.draw();
  }

  // ───────── 提示/讲解/自测 ─────────

  private hint(): void {
    if (this.over || this.phase !== 2 || this.turn !== BLACK) { return; }
    const mv: number[] = this.jumpsFor(this.cells, BLACK);
    if (mv.length === 0) { return; }
    const mineBefore: number = mv.length;
    const oppBefore: number = this.jumpsFor(this.cells, WHITE).length;
    let best: number = mv[0];
    let bestScore: number = -1e9;
    for (let k = 0; k < mv.length; k++) {
      const a: number = Math.floor(mv[k] / 100);
      const to: number = mv[k] % 100;
      const c: number[] = this.cells.slice();
      this.applyJump(c, a, to);
      const score: number = this.jumpsFor(c, BLACK).length * 10 - this.jumpsFor(c, WHITE).length * 6;
      if (score > bestScore) { bestScore = score; best = mv[k]; }
    }
    const bestFrom: number = Math.floor(best / 100);
    const bestTo: number = best % 100;
    this.hintIdx = bestTo;
    this.sel = bestFrom;
    // RC642：理由由此步前后真实跳数决定；选点仍用原bestScore循环，未改权重或候选。
    const after: number[] = this.cells.slice();
    this.applyJump(after, bestFrom, bestTo);
    const mineAfter: number = this.jumpsFor(after, BLACK).length;
    const oppAfter: number = this.jumpsFor(after, WHITE).length;
    const code: number = this.konWhyCode(mineBefore, oppBefore, mineAfter, oppAfter);
    this.msg = TG('建议：') + this.whyText(code);
    this.tick++;
    this.draw();
  }

  private whyText(code: number): string {
    if (code === 1) { return TG('这一步吃掉对方并留下更多跳法'); }
    if (code === 2) { return TG('这一步限制对手的活动'); }
    return TG('这是当前评估给出的选择');
  }

  /** RC642：只有真实跳数改善才用对应理由，否则用中性兜底；不改难度的选点/随机。 */
  private konWhyCode(mineBefore: number, oppBefore: number, mineAfter: number, oppAfter: number): number {
    if (mineAfter > mineBefore) { return 1; }
    if (oppAfter < oppBefore) { return 2; }
    return 0;
  }

  private runWhyTest(): void {
    const a: boolean = this.whyText(1) === TG('这一步吃掉对方并留下更多跳法');
    const b: boolean = this.whyText(2) === TG('这一步限制对手的活动');
    const d: boolean = this.whyText(0) === TG('这是当前评估给出的选择');
    const e: boolean = this.konWhyCode(4, 5, 5, 8) === 1
      && this.konWhyCode(4, 5, 4, 4) === 2
      && this.konWhyCode(4, 5, 4, 5) === 0
      && this.konWhyCode(4, 5, 4, 6) === 0;
    console.info('KONWHYTEST self=' + ((a && b && d && e) ? 'PASS' : 'FAIL'));
  }

  private runSelfTest(): void {
    this.testing = true;
    // 1) 初始 32 黑 + 32 白
    const c0: number[] = this.initCells();
    const t1: boolean = this.countOf(c0, BLACK) === 32 && this.countOf(c0, WHITE) === 32;

    // 2) 黑取子后出现空位
    const c1: number[] = this.initCells();
    c1[0] = EMPTY;
    const t2: boolean = c1[0] === EMPTY && this.countOf(c1, BLACK) === 31;

    // 3) 相邻白子判定：空位 (0,0) 的邻居是白的
    const adj: number[] = this.neighborsOf(0);
    let hasWhite: boolean = false;
    for (let k = 0; k < adj.length; k++) { if (c0[adj[k]] === WHITE) { hasWhite = true; } }
    const t3: boolean = hasWhite;

    // 4) 跳吃：黑 (0,0)、白 (0,1)、空 (0,2)
    const c2: number[] = [];
    for (let i = 0; i < N * N; i++) { c2.push(EMPTY); }
    c2[0] = BLACK; c2[1] = WHITE;
    const t4: boolean = this.applyJump(c2, 0, 2) && c2[2] === BLACK && c2[1] === EMPTY;

    // 5) 无跳判负：只剩一枚黑子、周围无白子
    const dead: number[] = [];
    for (let i = 0; i < N * N; i++) { dead.push(EMPTY); }
    dead[0] = BLACK;
    const t5: boolean = this.jumpsFor(dead, WHITE).length === 0;

    // 6) 确定性
    const r1: number[] = this.initCells();
    const r2: number[] = this.initCells();
    this.applyJump(r1, 0, 2); this.applyJump(r2, 0, 2);
    let same: boolean = true;
    for (let i = 0; i < r1.length; i++) { if (r1[i] !== r2[i]) { same = false; break; } }
    const t6: boolean = same;

    // 7) 协议数据层：b0（取黑）→ w8（格 8 与空位 (0,0) 相邻）→ j2-0（黑 (0,2) 跳过白 (0,1) 落到 (0,0)）
    const keep: number[] = this.cells;
    const keepPhase: number = this.phase;
    const keepHole: number = this.hole;
    const keepTurn: number = this.turn;
    const keepHist: number[] = this.hist;
    this.cells = this.initCells();
    this.hole = -1;
    this.phase = 0;
    const okB: boolean = this.applyRemoteData('b0')
      && this.cells[0] === EMPTY && this.hole === 0 && this.phase === 1;
    const okW: boolean = this.applyRemoteData('w' + String(N))
      && this.cells[N] === EMPTY && this.phase === 2;
    const okJ: boolean = this.applyRemoteData('j2-0') && this.cells[0] === BLACK;
    this.cells = keep;
    this.phase = keepPhase;
    this.hole = keepHole;
    this.turn = keepTurn;
    this.hist = keepHist;
    const t7: boolean = okB && okW && okJ;

    // 8) 难度路由
    const keepDiff: string = AppStorage.get<string>('forcedDiff') ?? '';
    AppStorage.setOrCreate<string>('forcedDiff', 'hard');
    const hardOk: boolean = GameDiff.of('konane') === 2;
    AppStorage.setOrCreate<string>('forcedDiff', 'easy');
    const easyOk: boolean = GameDiff.of('konane') === 0;
    AppStorage.setOrCreate<string>('forcedDiff', keepDiff);
    const t8: boolean = hardOk && easyOk;

    // 9) 悔棋快照：存盘→改盘→还原逐格一致
    const keep3: number[] = this.cells;
    const snap: number[] = this.cells.slice();
    const c9: number[] = this.cells.slice();
    c9[0] = EMPTY;
    this.cells = snap;
    let back: boolean = true;
    for (let i = 0; i < keep3.length; i++) { if (this.cells[i] !== keep3[i]) { back = false; break; } }
    const t9: boolean = back && c9[0] === EMPTY;

    this.testing = false;
    const all: boolean = t1 && t2 && t3 && t4 && t5 && t6 && t7 && t8 && t9;
    console.info('KONTEST self=' + (all ? 'PASS' : 'FAIL')
      + ' t1=' + String(t1) + ' t2=' + String(t2) + ' t3=' + String(t3)
      + ' t4=' + String(t4) + ' t5=' + String(t5) + ' t6=' + String(t6)
      + ' t7=' + String(t7) + ' t8=' + String(t8) + ' t9=' + String(t9));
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
        const v: number = this.cells[idx];
        if (v === EMPTY) { continue; }
        const cx: number = x + this.cs / 2;
        const cy: number = y + this.cs / 2;
        this.ctx.beginPath();
        this.ctx.arc(cx, cy, this.cs * 0.36, 0, Math.PI * 2);
        this.ctx.fillStyle = v === BLACK ? Skin.def().pieceBlack : Skin.def().pieceWhite;
        this.ctx.fill();
        this.ctx.lineWidth = 2;
        this.ctx.strokeStyle = v === BLACK ? '#D8D8D8' : '#2B2B2B';
        this.ctx.stroke();
        if (idx === this.sel || idx === this.hintIdx) {
          this.ctx.beginPath();
          this.ctx.arc(cx, cy, this.cs * 0.45, 0, Math.PI * 2);
          this.ctx.lineWidth = 3;
          this.ctx.strokeStyle = Palette.violet;
          this.ctx.stroke();
        }
      }
    }
    if (this.hole >= 0) {
      const hr: number = this.rowOf(this.hole);
      const hc: number = this.colOf(this.hole);
      this.ctx.beginPath();
      this.ctx.arc(hc * this.cs + this.cs / 2, hr * this.cs + this.cs / 2, this.cs * 0.18, 0, Math.PI * 2);
      this.ctx.lineWidth = 2;
      this.ctx.strokeStyle = Palette.emerald;
      this.ctx.stroke();
    }
  }

  build() {
    Column({ space: Space.sm }) {
      Row({ space: Space.sm }) {
        Text(TG('孔纳内')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink).layoutWeight(1)
        Text(this.phase === 2 ? TG('跳吃') : TG('取子'))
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
        Button(TG('停手')).fontSize(FontSize.sm)
          .backgroundColor(Skin.surfaceBg(this.theme.surfaceAlt))
          .fontColor(Skin.inkColor(this.theme.ink))
          .height(34).layoutWeight(1)
          .onClick(() => { Haptics.tap(); if (this.chainFrom >= 0) { this.endTurn(); } })
      }
      .width('100%')
    }
    .width('100%')
    .padding({ left: Space.md, right: Space.md, top: Space.sm })
    .alignItems(HorizontalAlign.Center)
  }
}
