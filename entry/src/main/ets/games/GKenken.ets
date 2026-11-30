/**
 * 聪明格（KenKen）—— 4×4 🧩
 *
 * 规则：每行、每列 1~4 各出现一次；每个「笼」（同色的一组格）里的数字按左上角
 *       标出的运算得到目标值（＋ − × ÷；单格笼就是那个数字本身）。
 * 胜负：行列合法 且 所有笼都满足 ⇒ 通关（solved=true）；步数用尽 ⇒ 失败。
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Bp } from '../core/Bp';
import { DemoBar } from '../components/DemoBar';
import { Demo } from '../core/Demo';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { GameResult } from '../core/GameRegistry';
import { I18n } from '../core/I18n';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';

const N: number = 4;
const CELLS: number = N * N;
const MAX_MOVES: number = 40;
const K1: number[] = [1, 2];
const K2: number[] = [3, 4];

interface Cage {
  cells: number[];
  target: number;
  op: string;   // 'TG(' 单格 | ')+' | '-' | '×' | '÷'
}

function range(n: number): number[] {
  const a: number[] = [];
  for (let i = 0; i < n; i++) {
    a.push(i);
  }
  return a;
}

/** 0..n-1 洗牌 */
function shuffled(n: number): number[] {
  const a: number[] = range(n);
  for (let i = a.length - 1; i > 0; i--) {
    const j: number = Math.floor(Math.random() * (i + 1));
    const t: number = a[i];
    a[i] = a[j];
    a[j] = t;
  }
  return a;
}

/** 半透明叠加：'#RRGGBB' + '1F' ⇒ '#1FRRGGBB' */
function tint(hex: string, alpha: string): string {
  return '#' + alpha + hex.substring(1);
}

@Component
export struct GKenken {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（lives）：MAX_MOVES 按难度换算
  // ★ 2026-11-28（第五批·中）：4×4 至少 16 次落子，livesNow(40) 困难档只有 24 步（只许 8 次改错）。
  //   下限抬到 28 步。
  @State private diffTotal: number = Math.max(GameDiff.livesNow(MAX_MOVES), 28);
  onFinish: (r: GameResult) => void = () => {};

  /** 出题时的完整解 */

  private solCells: number[] = [];
  /** ★ 2026-11-08 代打算出来的解（不依赖出题解）；空 = 未算 */
  private autoSol: number[] = [];

  /** 代打计时器（-1 = 未运行）。必须 @State */
  /** ★ 第 1161 轮：焦点框自绘用的当前聚焦元素 id
   *   （`.focusBox()` 从不渲染 ⇒ 改用 `.outline()` 自己画）*/

  @State private tvFocus: string = '';

  @State private autoId: number = -1;
  /** 演示动画（项目 C）：-1 = 未运行 */
  @State private demoId: number = -1;
  @State private demoLeft: number = 0;
  // ★ 2026-11-01 演示三拍（共用组件 DemoBar 承载展示）
  @State private demoMsg: string = '';
  @State private demoPhase: number = 0;
  @State private demoRound: number = 0;
  private demoHintText: string = '';   // 演示第 1 轮算出的提示，后续复用

  @State private vals: number[] = new Array<number>(CELLS).fill(0);
  @State private cages: Cage[] = [];
  @State private sel: number = 0;
  @State private moves: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private tip: string = TG('点格子，再点下面数字填入');

  private cageOf: number[] = new Array<number>(CELLS).fill(0);
  private anchor: boolean[] = new Array<boolean>(CELLS).fill(false);
  private startAt: number = 0;
  private finished: boolean = false;
  private rows: number[] = range(N);
  private k1: number[] = K1;
  private k2: number[] = K2;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GKenken')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = Math.max(GameDiff.livesNow(MAX_MOVES), 28);
    this.reset();
  }

  private row(i: number): number {
    return Math.floor(i / N);
  }

  private col(i: number): number {
    return i % N;
  }

  private nbrs(i: number): number[] {
    const out: number[] = [];
    const r: number = this.row(i);
    const c: number = this.col(i);
    if (r > 0) {
      out.push(i - N);
    }
    if (r < N - 1) {
      out.push(i + N);
    }
    if (c > 0) {
      out.push(i - 1);
    }
    if (c < N - 1) {
      out.push(i + 1);
    }
    return out;
  }

  // ── 出题：随机拉丁方 + 随机分笼 ──

  private makeCage(cells: number[], sol: number[]): Cage {
    if (cells.length === 1) {
      const one: Cage = { cells: cells, target: sol[cells[0]], op: '' };
      return one;
    }
    const vs: number[] = [];
    for (let i = 0; i < cells.length; i++) {
      vs.push(sol[cells[i]]);
    }
    if (cells.length === 2) {
      const a: number = vs[0];
      const b: number = vs[1];
      const ops: string[] = ['+', '×'];
      const tg: number[] = [a + b, a * b];
      if (a !== b) {
        ops.push('-');
        tg.push(Math.abs(a - b));
      }
      const hi: number = a > b ? a : b;
      const lo: number = a > b ? b : a;
      if (hi % lo === 0) {
        ops.push('÷');
        tg.push(hi / lo);
      }
      const pick: number = Math.floor(Math.random() * ops.length);
      const two: Cage = { cells: cells, target: tg[pick], op: ops[pick] };
      return two;
    }
    let s: number = 0;
    let p: number = 1;
    for (let i = 0; i < vs.length; i++) {
      s += vs[i];
      p *= vs[i];
    }
    if (Math.random() < 0.5) {
      const plus: Cage = { cells: cells, target: s, op: '+' };
      return plus;
    }
    const times: Cage = { cells: cells, target: p, op: '×' };
    return times;
  }

  private reset(): void {
    // 1) 随机拉丁方：基方阵 (r+c)%N 上做行/列/数字三重置换
    const rp: number[] = shuffled(N);
    const cp: number[] = shuffled(N);
    const dm: number[] = shuffled(N);
    const sol: number[] = new Array<number>(CELLS).fill(0);
    for (let r = 0; r < N; r++) {
      for (let c = 0; c < N; c++) {
        sol[r * N + c] = dm[(rp[r] + cp[c]) % N] + 1;
      }
    }

    // 2) 随机分笼：按随机顺序取未用格当笼心，最多再吞 2 个相邻未用格
    const order: number[] = shuffled(CELLS);
    const used: boolean[] = new Array<boolean>(CELLS).fill(false);
    const cages: Cage[] = [];
    const cageOf: number[] = new Array<number>(CELLS).fill(0);
    const anchor: boolean[] = new Array<boolean>(CELLS).fill(false);
    for (let k = 0; k < order.length; k++) {
      const start: number = order[k];
      if (used[start]) {
        continue;
      }
      used[start] = true;
      const cells: number[] = [start];
      const want: number = 1 + Math.floor(Math.random() * 3);
      const nb: number[] = this.nbrs(start);
      const perm: number[] = shuffled(nb.length);
      for (let t = 0; t < perm.length && cells.length < want; t++) {
        const cand: number = nb[perm[t]];
        if (!used[cand]) {
          used[cand] = true;
          cells.push(cand);
        }
      }
      const ci: number = cages.length;
      for (let t = 0; t < cells.length; t++) {
        cageOf[cells[t]] = ci;
      }
      anchor[start] = true;
      cages.push(this.makeCage(cells, sol));
    }

    this.cages = cages;
    this.cageOf = cageOf;
    this.anchor = anchor;
    // ★ 出题时的完整解留着（提示兜底 + 代打）
    this.solCells = sol.slice();
    this.autoSol = [];   // ★ 新题：代打解作废，下次 autoStep 重算
    this.vals = new Array<number>(CELLS).fill(0);
    this.sel = 0;
    this.moves = 0;
    this.over = false;
    this.won = false;
    this.finished = false;
    this.tip = TG('点格子，再点下面数字填入');
    this.startAt = Date.now();
  }

  // ── 判定 ──

  private cageValue(c: Cage): number {
    let s: number = 0;
    let p: number = 1;
    let hi: number = 0;
    let lo: number = 9;
    for (let i = 0; i < c.cells.length; i++) {
      const v: number = this.vals[c.cells[i]];
      s += v;
      p *= v;
      if (v > hi) {
        hi = v;
      }
      if (v < lo) {
        lo = v;
      }
    }
    if (c.op === '+') {
      return s;
    }
    if (c.op === '×') {
      return p;
    }
    if (c.op === '-') {
      return hi - lo;
    }
    if (c.op === '÷') {
      return lo > 0 && hi % lo === 0 ? hi / lo : -1;
    }
    return this.vals[c.cells[0]];
  }

  private cageOk(c: Cage): boolean {
    for (let i = 0; i < c.cells.length; i++) {
      if (this.vals[c.cells[i]] === 0) {
        return false;
      }
    }
    return this.cageValue(c) === c.target;
  }

  private cagesDone(): number {
    let n: number = 0;
    for (let i = 0; i < this.cages.length; i++) {
      if (this.cageOk(this.cages[i])) {
        n++;
      }
    }
    return n;
  }

  private latinOk(): boolean {
    for (let r = 0; r < N; r++) {
      const seen: number[] = [];
      for (let c = 0; c < N; c++) {
        const v: number = this.vals[r * N + c];
        if (v === 0 || seen.indexOf(v) >= 0) {
          return false;
        }
        seen.push(v);
      }
    }
    for (let c = 0; c < N; c++) {
      const seen: number[] = [];
      for (let r = 0; r < N; r++) {
        const v: number = this.vals[r * N + c];
        if (v === 0 || seen.indexOf(v) >= 0) {
          return false;
        }
        seen.push(v);
      }
    }
    return true;
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    const r: GameResult = {
      gameId: 'kenken',
      solved: solved,
      score: solved ? Math.max(100, 1000 - this.moves * 20) : this.cagesDone() * 50,
      durationMs: Date.now() - this.startAt,
      levelReached: this.cagesDone()
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  // ── 输入 ──

  private setVal(i: number, v: number): void {
    const n: number[] = this.vals.slice();
    n[i] = v;
    this.vals = n;
  }
  // ═══════════ 提示 + 代打（2026-10-24 第三期）═══════════
  private computeHint(): HintResult {
    const t0: number = Date.now();
    for (let i = 0; i < CELLS; i++) {
      if (this.vals[i] === 0 && this.solCells[i] > 0) {
        const r: number = Math.floor(i / N) + 1;
        const c: number = (i % N) + 1;
        return Hint.make([i],
          TG2('第 {0} 行第 {1} 列应该填 {2}', String(r), String(c), String(this.solCells[i])),
          TG2('Row {0}, column {1} should be {2}', String(r), String(c), String(this.solCells[i])), t0);
      }
    }
    return Hint.none('none');
  }

  private askHint(): void {
    // ★★★ 2026-11-01 真机排查抓到（批量改造的残留）：
    //   这 16 款用的是**自绘按钮行**（不是 HintBar），所以 HintBar 那套 `disabled` 保护没轮到它们。
    //   后果：演示期间按「提示」会在正在变化的棋盘上算 computeHint（结果不可靠）；
    //         按「AI 代打」会**再起一个计时器**，和演示计时器同时改棋盘 ⇒ 局面乱套。
    //   ⇒ 这里让「先停演示，再执行」—— 比禁用更符合直觉（用户想操作就给他操作）。
    if (this.demoId >= 0) { this.demoStop(); }
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一局暂时给不出提示'));
  }

  /** ★ AI 代打：用出题时的完整解，一格一格填 */
  // ═══════════ 演示动画（项目 C）═══════════
  // ★ 两条退出路径：
  //   ① 演完 6 步（demoFinish）⇒ **必须 reset()**：成绩/记录回到干净开局
  //   ② 玩家碰了（demoStop）  ⇒ **不 reset**：他们那一下就是要开始玩
  // ═══════════ 演示动画 · 三拍（2026-11-01）
  // ★ 旧版 `demoStep()` 一个 tick 直接 `autoStep()`，匀速连发 ⇒ 玩家看不出在演什么。
  // ★ 新版三拍：引导(720) → 执行(280) → 结果(1150)，3 轮 ≈ 6.5 秒。
  // ★ 引导拍的文案用**本游戏自己的 computeHint()** —— 它本来就知道该指哪里。
  // ★ 演示期间按钮置灰（本页 demoId 直传），结束后 reset 回干净开局。
  private demoBeat(): number {
    if (this.demoId < 0) { return -1; }

    if (this.demoPhase === 0) {
      if (this.demoRound >= 3) { this.demoFinish(); return -1; }
      // ★★ 2026-11-01：`computeHint()` 在部分游戏里很贵（数独要回溯求解）。
      //   演示 3 轮各调一次 = 3 次昂贵计算，可能把主线程拖到 ANR
      //   （真机上抓到过一次 THREAD_BLOCK_6S）。
      //   ⇒ **只在第 1 轮算一次**，后续轮次复用同一句；算不出来才退回通用文案。
      if (this.demoRound === 0) {
        const hr: HintResult = this.computeHint();
        this.demoHintText = (hr.ok && hr.zh.length > 0) ? hr.zh : '';
      }
      if (this.demoHintText.length > 0) {
        this.demoMsg = TG2('看这里：{0}', this.demoHintText);
      } else {
        this.demoMsg = TG2('看清楚：这是第 {0} 步', String(this.demoRound + 1));
      }
      Haptics.tick();
      this.demoPhase = 1;
      return Demo.GUIDE_MS;
    }

    if (this.demoPhase === 1) {
      const more: boolean = this.autoStep();
      if (!more) { this.demoFinish(); return -1; }
      Haptics.tap();
      this.demoPhase = 2;
      return Demo.ACT_MS;
    }

    this.demoRound = this.demoRound + 1;
    this.demoMsg = this.demoRound >= 3
      ? TG('就是这样玩。碰一下屏幕，换你来')
      : TG('看到了吗？再看一遍');
    this.demoPhase = 0;
    if (this.demoRound >= 3) { this.demoFinish(); }
    return Demo.RESULT_MS;
  }

  private demoFinish(): void {
    this.demoPhase = 0;
    this.demoRound = 0;
    this.demoMsg = '';
    if (this.demoId >= 0) {
      Demo.stop(this.demoId);
      this.demoId = -1;
    }
    this.reset();
  }

  private demoStop(): void {
    this.demoFinish();
  }

  private demoStart(): void {
    if (this.demoId >= 0) { return; }
    this.demoPhase = 0;
    this.demoRound = 0;
    this.demoMsg = TG('看清楚：接下来演示给你看');
    this.demoId = Demo.run((_p: number) => this.demoBeat());
  }

  private autoStep(): boolean {
    if (this.over) {
      return false;
    }
    // ★ 2026-11-08（ai-fixer-a）**不再抄出题解 solCells**：用 4×4 的行/列不重复 + 笼子约束
    //   现场回溯求解，再走一步（玩家看到的是"它一格一格推"）。
    if (this.autoSol.length !== CELLS) {
      this.autoSol = this.solveKenken();
    }
    if (this.autoSol.length !== CELLS) {
      return false;
    }
    for (let i = 0; i < CELLS; i++) {
      if (this.vals[i] !== this.autoSol[i]) {
        this.sel = i;
        this.put(this.autoSol[i]);
        return !this.over;
      }
    }
    return false;
  }

  /** ★ 2026-11-08 代打求解：只用棋盘自己的规则（不读 solCells） */
  private solveKenken(): number[] {
    if (this.cages.length === 0) {
      return [];
    }
    const board: number[] = new Array<number>(CELLS).fill(0);
    const ok: boolean = this.kkFill(board, 0);
    return ok ? board : [];
  }

  /** 回溯：按格子顺序填 1..N，行/列不重复 + 每个笼子「部分可行」 */
  private kkFill(board: number[], idx: number): boolean {
    if (idx >= CELLS) {
      return true;
    }
    if (board[idx] !== 0) {
      return this.kkFill(board, idx + 1);
    }
    const r: number = Math.floor(idx / N);
    const c: number = idx % N;
    for (let v = 1; v <= N; v++) {
      let dup: boolean = false;
      for (let k = 0; k < N; k++) {
        if (board[r * N + k] === v || board[k * N + c] === v) {
          dup = true;
          break;
        }
      }
      if (dup) {
        continue;
      }
      board[idx] = v;
      if (this.kkCageOk(this.cageOf[idx], board) && this.kkFill(board, idx + 1)) {
        return true;
      }
      board[idx] = 0;
    }
    return false;
  }

  /** 笼子「部分可行」判断（全填满时必须等于目标） */
  private kkCageOk(ci: number, board: number[]): boolean {
    if (ci < 0 || ci >= this.cages.length) {
      return true;
    }
    const cage: Cage = this.cages[ci];
    const n: number = cage.cells.length;
    let filled: number = 0;
    let sum: number = 0;
    let prod: number = 1;
    let hi: number = 0;
    let lo: number = 99;
    for (let k = 0; k < n; k++) {
      const v: number = board[cage.cells[k]];
      if (v > 0) {
        filled = filled + 1;
        sum = sum + v;
        prod = prod * v;
        if (v > hi) { hi = v; }
        if (v < lo) { lo = v; }
      }
    }
    if (filled === 0) {
      return true;
    }
    if (filled === n) {
      if (cage.op === '+') { return sum === cage.target; }
      if (cage.op === '×') { return prod === cage.target; }
      if (cage.op === '-') { return hi - lo === cage.target; }
      if (cage.op === '÷') { return lo > 0 && hi === lo * cage.target; }
      return sum === cage.target;   // 单格
    }
    // 部分填：只对 +/× 做上界剪枝，其余不剪
    if (cage.op === '+') { return sum < cage.target; }
    if (cage.op === '×') { return prod < cage.target; }
    return true;
  }

  private askAuto(): void {
    if (LanRace.isRacing()) { return; }   // 联机禁用（奥森硬约束）
    // ★★★ 2026-11-01 真机排查抓到（批量改造的残留）：
    //   这 16 款用的是**自绘按钮行**（不是 HintBar），所以 HintBar 那套 `disabled` 保护没轮到它们。
    //   后果：演示期间按「提示」会在正在变化的棋盘上算 computeHint（结果不可靠）；
    //         按「AI 代打」会**再起一个计时器**，和演示计时器同时改棋盘 ⇒ 局面乱套。
    //   ⇒ 这里让「先停演示，再执行」—— 比禁用更符合直觉（用户想操作就给他操作）。
    if (this.demoId >= 0) { this.demoStop(); }
    Haptics.tap();
    if (this.autoId >= 0) {
      this.stopAuto();
      Hint.toast(TG('已停止代打'));
      return;
    }
    Hint.toast(TG('AI 开始代打…'));
    this.autoId = Hint.autoRun(() => this.autoStep(), () => { this.autoId = -1; });
  }

  private stopAuto(): void {
    if (this.autoId >= 0) {
      Hint.autoStop(this.autoId);
      this.autoId = -1;
    }
  }


  private put(d: number): void {
    if (this.over) {
      return;
    }
    this.setVal(this.sel, d);
    this.moves++;
    this.check();
  }

  private clearSel(): void {
    if (this.over) {
      return;
    }
    this.setVal(this.sel, 0);
    this.moves++;
    this.check();
  }

  private tapCell(i: number): void {
    if (this.over) {
      return;
    }
    this.sel = i;
  }

  private check(): void {
    if (this.finished) {
      return;
    }
    const done: number = this.cagesDone();
    if (done === this.cages.length && this.latinOk()) {
      this.over = true;
      this.won = true;
      this.tip = TG('🎉 行列合法、笼全满足，通关！');
      this.finish(true);
      return;
    }
    if (this.moves >= this.diffTotal) {
      this.over = true; this.won = false;
      this.tip = TG('步数用尽，重开一题吧');
      this.finish(false);
      return;
    }
    this.tip = TG2('笼完成 {0} / {1}', String(done), String(this.cages.length)) +
      (this.latinOk() ? TG(' · 行列已合法') : TG(' · 行列还差一点'));
  }

  build() {
    Column({ space: Space.xxs }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('步数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.moves) + '/' + String(this.diffTotal))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('笼完成'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.cagesDone()) + '/' + String(this.cages.length))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('已填'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.filled()) + '/' + String(CELLS))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
      }
      .width('100%')

      Column({ space: 2 }) {
        ForEach(this.rows, (r: number) => {
          Row({ space: 2 }) {
            ForEach(this.rows, (c: number) => {
              Column() {
              Text(this.anchor[((r * N + c))] ? this.clue(((r * N + c))) : '')
              .fontSize(FontSize.xxs)
              .fontColor(this.theme.inkFaint)
              .width('100%')
              .textAlign(TextAlign.Start)
              Text(this.vals[(r * N + c)] === 0 ? '' : String(this.vals[(r * N + c)]))
              .fontSize(FontSize.xl)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.cageOk(this.cages[this.cageOf[(r * N + c)]]) ? Palette.emerald : this.theme.ink)
              .layoutWeight(1)
              .width('100%')
              .textAlign(TextAlign.Center)
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .padding(2)
              .backgroundColor(tint(Palette.wheel[this.cageOf[(r * N + c)] % Palette.wheel.length], '22'))
              .borderRadius(Radius.xs)
              .border({ width: this.sel === (r * N + c) ? 2 : 1, color: this.sel === (r * N + c) ? Palette.primary : this.theme.line })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L593'; })
              .onBlur(() => { if (this.tvFocus === 'L593') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L593', Radius.xs))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tapCell((r * N + c)); }); })
              .onClick(() => {
              Haptics.tick();
              this.tapCell((r * N + c));
              })
            }, (c: number) => 'nc' + r + '-' + c)
          }
          .width('100%')
        }, (r: number) => 'nr' + r)
      }
      // ★★ 2026-11-01 真机（横屏 853×533）：棋盘宽度没有上限，
      //   而格子在 Row(width 100%) 里 `layoutWeight(1) + aspectRatio(1)`
      //   ⇒ **棋盘高 = 棋盘宽 = 813vp**，数字键与按钮被挤出屏幕（截图拍到）。
      //   ⇒ 与扫雷/不等式同一类修法：边长取 min(可用宽, 可用高)。
      // ★★★ 2026-11-09（perf-hunter 横屏 12 款抽检）：底部数字键盘行 bounds 只有 51px 高
      //   （正常 ~130px）⇒ **被屏幕底边裁掉约 80px，用户点不到按键下半截**。
      //   根因：本行下方那句 `Math.max(200, Bp.height - 360)` —— **下限 200 反噬**：
      //     屏高 533 时 `533 − 360 = 173 < 200`，下限把棋盘撑回 200，
      //     多出的 27vp（≈79px）正好把键盘顶出屏幕 —— 与实测 80px 缺口吻合。
      //   ⇒ 判据 1802：约束加在**棋盘容器**上（不动子项）；矮屏把下限降到 150、留白 360 → 380。
      //   ★ 手机零回归：`Bp.height >= 600` 时与原来的式子逐字一致。
      .width(Math.min(Bp.width - 2 * Space.lg,
        Math.max(Bp.height < 600 ? 150 : 200,
          Bp.height < 600 ? Bp.height - 380 : Bp.height - 360)))
      .padding(Space.sm)
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.md)

      Text(this.tip)
        .fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).animation({ duration: Motion.fast, curve: Motion.snap() }).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: Space.sm }) {
        Button(TG('提示'))
          .layoutWeight(1)
          .height(Cell.of(38))
          // ★★★ 2026-10-31：这个「提示」按钮原来**没有 backgroundColor** ⇒
          //   用 ArkUI 平台默认色，与全项目 HintBar 的 Palette.cyan 不一致。
          .backgroundColor(Palette.cyan)
          .fontColor(Accent.inkOn(Palette.cyan))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L626'; })
          .onBlur(() => { if (this.tvFocus === 'L626') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L626'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
          .onClick(() => {
            this.askHint();
          })
        Button(LanRace.isRacing() ? TG('联机禁用')
          : (this.demoId >= 0 ? TG('演示中…') : (this.autoId >= 0 ? TG('停代打') : TG('AI 代打'))))
          .layoutWeight(1)
          .height(Cell.of(38))
                    // ★★★ 2026-11-01 奥森硬约束：**AI 代打在联机对战中不能启用**
          //   这 16 款是自绘按钮行，HintBar 那套保护没走到它们身上
          .enabled(!LanRace.isRacing())
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L639'; })
          .onBlur(() => { if (this.tvFocus === 'L639') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L639'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askAuto(); }); })
          .onClick(() => {
            this.askAuto();
          })
      }
      .width('100%')
      // ★ 2026-11-09 判据 1829（主轴版）：**控件行不许被压缩** —— 默认 `flexShrink(1)`
      //   ⇒ 内容一超高就先挤它（实测键位行被压到 51px 高，正常 130px）。给 0 保底。
      .flexShrink(0)

      Row({ space: Space.xs }) {
        ForEach(this.k1, (d: number) => {
          Text(String((d)))
          .fontSize(FontSize.lg)
          .fontWeight(FontWeight.Bold)
          .fontColor(Accent.inkOn(Palette.cyan))
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(Cell.tap(44))
          .backgroundColor(Palette.cyan)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L660'; })
          .onBlur(() => { if (this.tvFocus === 'L660') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L660', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.put((d)); }); })
          .onClick(() => {
          Haptics.tick();
          this.put((d));
          })
        }, (d: number) => 'na' + d)
        ForEach(this.k2, (d: number) => {
          Text(String((d)))
          .fontSize(FontSize.lg)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.theme.ink)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height(Cell.tap(44))
          .backgroundColor(this.theme.surface)
          .borderRadius(Radius.sm)
          .shadow(Shadow.card)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L679'; })
          .onBlur(() => { if (this.tvFocus === 'L679') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L679', Radius.sm))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.put((d)); }); })
          .onClick(() => {
          Haptics.tick();
          this.put((d));
          })
        }, (d: number) => 'nb' + d)
        this.delBtn()
      }
      .width('100%')
      // ★ 2026-11-09 判据 1829（主轴版）：**控件行不许被压缩** —— 默认 `flexShrink(1)`
      //   ⇒ 内容一超高就先挤它（实测键位行被压到 51px 高，正常 130px）。给 0 保底。
      .flexShrink(0)

      Button(this.over ? (this.won ? TG('已通关 🎉') : TG('已结束')) : TG('重开一题'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md)
        .fontColor(Accent.inkOn(Palette.emerald))
        .backgroundColor(Palette.emerald)
        .borderRadius(Radius.md)
        .width('100%')
        .height(Cell.tap(44))
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L699'; })
        .onBlur(() => { if (this.tvFocus === 'L699') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L699'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }

  private filled(): number {
    let n: number = 0;
    for (let i = 0; i < CELLS; i++) {
      if (this.vals[i] !== 0) {
        n++;
      }
    }
    return n;
  }





  private clue(i: number): string {
    const c: Cage = this.cages[this.cageOf[i]];
    if (c.op === '') {
      return String(c.target);
    }
    return String(c.target) + c.op;
  }





  @Builder
  delBtn() {
    Text('⌫')
      .accessibilityText(TG('删除'))
      .fontSize(FontSize.lg)
      .fontColor(Palette.rose)
      .textAlign(TextAlign.Center)
      .layoutWeight(1)
      .height(Cell.tap(44))
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.sm)
      .focusable(Tv.on())
      .onFocus(() => { this.tvFocus = 'L753'; })
      .onBlur(() => { if (this.tvFocus === 'L753') { this.tvFocus = ''; } })
      .outline(Tv.focusOutline(this.tvFocus === 'L753', Radius.sm))
      .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.clearSel(); }); })
      .onClick(() => {
        Haptics.tick();
        this.clearSel();
      })
  }
}
