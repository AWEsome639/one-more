/**
 * 磁铁（Magnets）—— 4×4 / 8 组磁铁 🧲
 *
 * 棋盘被切成 8 组「横着相邻的两格」= 一块磁铁的两端。
 * 规则：每块磁铁一端是正极 ＋、另一端是负极 －（不能两端同极）；
 *       最右一列数字 = 该行正极的个数，最下一行数字 = 该列正极的个数。
 * 玩法：点格子循环切换 空 → ＋ → － → 空。
 * 胜负：8 块磁铁都成一正一负 且 行列正极数全部对上 ⇒ 通关；步数用尽 ⇒ 失败。
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { DemoBar } from '../components/DemoBar';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
// ★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Tv } from '../core/Tv';

const N: number = 4;
const CELLS: number = N * N;
/** 8 块磁铁最省也要 8×3=24 下（＋ 一下、－ 两下）⇒ 上限给足，别让手滑的人赢不了 */
const MAX_MOVES: number = 60;
const PLUS: number = 1;
const MINUS: number = 2;
const CLUE_W: number = 44;
// ★ 2026-11-15（判据 2674）：dump 实测：`layoutWeight(1)` 会覆盖父容器 .width()、子元素
//   aspectRatio() 与 constraintSize()（棋盘实测 793vp、格子 544x288 不是正方形）
//   ⇒ 改成**显式尺寸**。可用高约 293vp：4×52 + 3×1 + 44 = 255vp ✅ 装得下、留 38vp 余量。
const MAG_CELL: number = 52;
// ★ 2026-11-15 08:4x：44 → 40。
//   44 实测：底部线索行已渲染（lowest='4＋' y2=1600）但被切；4×40+3 = 163vp，再省 16vp = 48px。
//   历史：52 → 48 → 44 → 40。
//   上一档 48 实测：board=144x144、blk 仍 2/48px；dump 显示最后一个溢出者是**底部线索行**（d=7 Row, y2=1600）。
//   4×44 + 3 = 179vp，比 195vp 再省 16vp = **48px**。
//   历史：52 → 48。dump+截图确认 4 行已回来，但**底部横向线索行 3+ 1+ 1+ 3+ 仍在屏外**；
//   4×48 + 3 + 44 = 239vp，比原来省 16vp = **48px**，正好清掉那个 48px。

function range(n: number): number[] {
  const a: number[] = [];
  for (let i = 0; i < n; i++) {
    a.push(i);
  }
  return a;
}

@Component
export struct GMagnets {
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（lives）：MAX_MOVES 按难度换算
  @State private diffTotal: number = GameDiff.livesNow(MAX_MOVES);
  onFinish: (r: GameResult) => void = () => {};

  /** 代打计时器（-1 = 未运行）。必须 @State，按钮文字才会变 */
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

  @State private marks: number[] = new Array<number>(CELLS).fill(0);
  @State private rowClue: number[] = new Array<number>(N).fill(0);
  @State private colClue: number[] = new Array<number>(N).fill(0);
  @State private moves: number = 0;
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private tip: string = TG('点格子切换 空 → ＋ → －');

  private startAt: number = 0;
  private finished: boolean = false;
  private rows: number[] = range(N);

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GMagnets')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.livesNow(MAX_MOVES);
    this.reset();
  }

  /** 每块磁铁的两端下标 */
  private dominoA(r: number, d: number): number {
    return r * N + d * 2;
  }

  private reset(): void {
    const sol: number[] = new Array<number>(CELLS).fill(0);
    const rc: number[] = new Array<number>(N).fill(0);
    const cc: number[] = new Array<number>(N).fill(0);
    for (let r = 0; r < N; r++) {
      for (let d = 0; d < 2; d++) {
        const a: number = this.dominoA(r, d);
        const b: number = a + 1;
        if (Math.random() < 0.5) {
          sol[a] = PLUS;
          sol[b] = MINUS;
        } else {
          sol[a] = MINUS;
          sol[b] = PLUS;
        }
      }
    }
    for (let i = 0; i < CELLS; i++) {
      if (sol[i] === PLUS) {
        rc[Math.floor(i / N)]++;
        cc[i % N]++;
      }
    }
    this.rowClue = rc;
    this.colClue = cc;
    this.marks = new Array<number>(CELLS).fill(0);
    this.moves = 0;
    this.over = false;
    this.won = false;
    this.finished = false;
    this.tip = TG('点格子切换 空 → ＋ → －');
    this.startAt = Date.now();
  }

  // ── 判定 ──

  private plusInRow(r: number): number {
    let n: number = 0;
    for (let c = 0; c < N; c++) {
      if (this.marks[r * N + c] === PLUS) {
        n++;
      }
    }
    return n;
  }

  private plusInCol(c: number): number {
    let n: number = 0;
    for (let r = 0; r < N; r++) {
      if (this.marks[r * N + c] === PLUS) {
        n++;
      }
    }
    return n;
  }

  private dominoesOk(): boolean {
    for (let r = 0; r < N; r++) {
      for (let d = 0; d < 2; d++) {
        const a: number = this.dominoA(r, d);
        const b: number = a + 1;
        const x: number = this.marks[a];
        const y: number = this.marks[b];
        if (x === 0 || y === 0 || x === y) {
          return false;
        }
      }
    }
    return true;
  }

  private linesOk(): boolean {
    for (let r = 0; r < N; r++) {
      if (this.plusInRow(r) !== this.rowClue[r]) {
        return false;
      }
    }
    for (let c = 0; c < N; c++) {
      if (this.plusInCol(c) !== this.colClue[c]) {
        return false;
      }
    }
    return true;
  }

  private placed(): number {
    let n: number = 0;
    for (let i = 0; i < CELLS; i++) {
      if (this.marks[i] !== 0) {
        n++;
      }
    }
    return n;
  }

  private goodDominoes(): number {
    let n: number = 0;
    for (let r = 0; r < N; r++) {
      for (let d = 0; d < 2; d++) {
        const a: number = this.dominoA(r, d);
        const x: number = this.marks[a];
        const y: number = this.marks[a + 1];
        if (x !== 0 && y !== 0 && x !== y) {
          n++;
        }
      }
    }
    return n;
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    const r: GameResult = {
      gameId: 'magnets',
      solved: solved,
      score: solved ? Math.max(100, 1000 - this.moves * 20) : this.goodDominoes() * 60,
      durationMs: Date.now() - this.startAt,
      levelReached: this.goodDominoes()
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private check(): void {
    if (this.finished) {
      return;
    }
    if (this.dominoesOk() && this.linesOk()) {
      this.over = true;
      this.won = true;
      this.tip = TG('🎉 磁铁成对、行列正极数全对，通关！');
      this.finish(true);
      return;
    }
    if (this.moves >= this.diffTotal) {
      this.over = true; this.won = false;
      this.tip = TG('步数用尽，重开一题吧');
      this.finish(false);
      return;
    }
    this.tip = TG2('磁铁成对 {0}/8', String(this.goodDominoes()));
  }

  // ═══════════ 磁铁求解器（2026-10-24 第三期）═══════════
  // 4×4 = 8 对磁铁，每对两种朝向 ⇒ 最多 256 种组合，DFS 秒出。
  // 有了它：提示能兜底，代打能一路做到通关。

  private magDfs(k: number, marks: number[], rowHave: number[], colHave: number[]): boolean {
    if (k >= 2 * N) {
      for (let r = 0; r < N; r++) {
        if (rowHave[r] !== this.rowClue[r]) {
          return false;
        }
      }
      for (let c = 0; c < N; c++) {
        if (colHave[c] !== this.colClue[c]) {
          return false;
        }
      }
      return true;
    }
    const r: number = Math.floor(k / 2);
    const a: number = this.dominoA(r, k % 2);
    const b: number = a + 1;
    // 朝向一：a = ＋，b = －
    if (rowHave[r] + 1 <= this.rowClue[r] && colHave[a % N] + 1 <= this.colClue[a % N]) {
      marks[a] = PLUS;
      marks[b] = MINUS;
      rowHave[r]++;
      colHave[a % N]++;
      if (this.magDfs(k + 1, marks, rowHave, colHave)) {
        return true;
      }
      rowHave[r]--;
      colHave[a % N]--;
      marks[a] = 0;
      marks[b] = 0;
    }
    // 朝向二：a = －，b = ＋
    if (rowHave[r] + 1 <= this.rowClue[r] && colHave[b % N] + 1 <= this.colClue[b % N]) {
      marks[a] = MINUS;
      marks[b] = PLUS;
      rowHave[r]++;
      colHave[b % N]++;
      if (this.magDfs(k + 1, marks, rowHave, colHave)) {
        return true;
      }
      rowHave[r]--;
      colHave[b % N]--;
      marks[a] = 0;
      marks[b] = 0;
    }
    return false;
  }

  /** 求一个完整解；无解返回空数组 */
  private solveMagnets(): number[] {
    const marks: number[] = new Array<number>(CELLS).fill(0);
    const rowHave: number[] = new Array<number>(N).fill(0);
    const colHave: number[] = new Array<number>(N).fill(0);
    if (!this.magDfs(0, marks, rowHave, colHave)) {
      return [];
    }
    return marks;
  }

  /**
   * ★ 2026-10-23 第二期：磁铁提示（计数法第 6 次复用）
   *
   * 判据（见 linesOk）：每行每列的 ＋ 数量必须正好等于该行/列的数字。
   * ⇒ 若某行"还缺的＋数"正好等于"这行的空格数" ⇒ 那些空格必须全填＋。
   *    列同理。
   *
   * 只推「必须是＋」，不推「必须是−」（这款只有三种状态，宁可少给）。
   */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    // 按行找
    for (let r = 0; r < N; r++) {
      let have: number = 0;
      let empty: number = 0;
      let last: number = -1;
      for (let c = 0; c < N; c++) {
        const v: number = this.marks[r * N + c];
        if (v === PLUS) {
          have++;
        } else if (v === 0) {
          empty++;
          last = r * N + c;
        }
      }
      const need: number = this.rowClue[r] - have;
      // ★ 2026-10-24 补：还要看**列**。填这个＋会让它所在列也多一个＋，
      //   若那一列已经满了 ⇒ 填了就是违规（单测 3017 组里 1274 例）。
      const lastCol: number = last % N;
      const colFull: boolean = this.plusInCol(lastCol) >= this.colClue[lastCol];
      if (need > 0 && empty > 0 && need === empty && last >= 0 && !colFull) {
        const rr: number = r + 1;
        const cc: number = (last % N) + 1;
        return Hint.make([last],
          TG2('第 {0} 行第 {1} 列必须填＋ —— 这一行还缺 {2} 个＋，正好只剩 {2} 个空格',
            String(rr), String(cc), String(need)),
          TG2('Row {0}, column {1} must be + — this row still needs {2}, exactly the empty cells left',
            String(rr), String(cc), String(need)), t0);
      }
    }
    // 按列找
    for (let c = 0; c < N; c++) {
      let have: number = 0;
      let empty: number = 0;
      let last: number = -1;
      for (let r = 0; r < N; r++) {
        const v: number = this.marks[r * N + c];
        if (v === PLUS) {
          have++;
        } else if (v === 0) {
          empty++;
          last = r * N + c;
        }
      }
      const need: number = this.colClue[c] - have;
      const lastRow: number = Math.floor(last / N);
      const rowFull: boolean = this.plusInRow(lastRow) >= this.rowClue[lastRow];
      if (need > 0 && empty > 0 && need === empty && last >= 0 && !rowFull) {
        const rr: number = Math.floor(last / N) + 1;
        const cc: number = c + 1;
        return Hint.make([last],
          TG2('第 {0} 行第 {1} 列必须填＋ —— 这一列还缺 {2} 个＋，正好只剩 {2} 个空格',
            String(rr), String(cc), String(need)),
          TG2('Row {0}, column {1} must be + — this column still needs {2}, exactly the empty cells left',
            String(rr), String(cc), String(need)), t0);
      }
    }
    // ★ 2026-10-24 第三期：计数规则找不到时，用求解器兜底
    const sol: number[] = this.solveMagnets();
    if (sol.length > 0) {
      for (let i = 0; i < CELLS; i++) {
        if (sol[i] !== 0 && this.marks[i] !== sol[i]) {
          const r: number = Math.floor(i / N) + 1;
          const c: number = (i % N) + 1;
          const want: string = sol[i] === PLUS ? '＋' : '－';
          return Hint.make([i],
            TG2('第 {0} 行第 {1} 列应该是 {2}（求解器算出来的完整解）',
              String(r), String(c), want),
            TG2('Row {0}, column {1} should be {2} (full solution)', String(r), String(c), want), t0);
        }
      }
    }
    return Hint.none('none');
  }

  /**
   * ★★ 2026-10-24 第三期：AI 代打（磁铁，一次点一格）
   * 用求解器算出完整解，然后一格一格点到位（tap 是 空→＋→－ 循环）。
   */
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
    const sol: number[] = this.solveMagnets();
    if (sol.length === 0) {
      return false;
    }
    for (let i = 0; i < CELLS; i++) {
      if (sol[i] !== 0 && this.marks[i] !== sol[i]) {
        this.tap(i);
        return !this.over;
      }
    }
    return false;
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

  private askHint(): void {
    // ★★★ 2026-11-01 真机排查抓到（批量改造的残留）：
    //   这 16 款用的是**自绘按钮行**（不是 HintBar），所以 HintBar 那套 `disabled` 保护没轮到它们。
    //   后果：演示期间按「提示」会在正在变化的棋盘上算 computeHint（结果不可靠）；
    //         按「AI 代打」会**再起一个计时器**，和演示计时器同时改棋盘 ⇒ 局面乱套。
    //   ⇒ 这里让「先停演示，再执行」—— 比禁用更符合直觉（用户想操作就给他操作）。
    if (this.demoId >= 0) { this.demoStop(); }
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一步看不出哪格必须填＋'));
  }

  private tap(i: number): void {
    if (this.over) {
      return;
    }
    const nm: number[] = this.marks.slice();
    nm[i] = (nm[i] + 1) % 3;
    this.marks = nm;
    this.moves++;
    this.check();
  }

  build() {
    Column({ space: Bp.isShort() ? Space.xs : Space.md }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      Row({ space: Space.sm }) {
        Button(TG('提示'))

          .fontSize(FontSize.sm)

          .fontColor(Accent.inkOn(Palette.cyan))

          .backgroundColor(Palette.cyan)

          .borderRadius(Radius.md)

          // ★ 2026-10-24 修（同一个坑第二次）：Column 的直接子元素不能用 layoutWeight 当宽度
          .layoutWeight(1)
          .height(46)


          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L657'; })
          .onBlur(() => { if (this.tvFocus === 'L657') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L657'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
          .onClick(() => {

            this.askHint();

          })

        Button(LanRace.isRacing() ? TG('联机禁用')
          : (this.demoId >= 0 ? TG('演示中…') : (this.autoId >= 0 ? TG('停代打') : TG('AI 代打'))))

          .layoutWeight(1)

          .height(46)

          // ★★★ 2026-10-31（按 Button 分块修）：这个「AI 代打」按钮**没有 backgroundColor**
          //   ⇒ 用 ArkUI 平台默认蓝，与 HintBar 的 Palette.cyan 不一致。
          .backgroundColor(Palette.cyan)
          .fontColor(Accent.inkOn(Palette.cyan))
                    // ★★★ 2026-11-01 奥森硬约束：**AI 代打在联机对战中不能启用**
          //   这 16 款是自绘按钮行，HintBar 那套保护没走到它们身上
          .enabled(!LanRace.isRacing())
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L680'; })
          .onBlur(() => { if (this.tvFocus === 'L680') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L680'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askAuto(); }); })
          .onClick(() => {

            this.askAuto();

          })

        Button(this.over ? (this.won ? TG('已通关 🎉') : TG('已结束')) : TG('重开一题'))
        .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(Accent.inkOn(Palette.rose))
          .backgroundColor(Palette.rose)
          .borderRadius(Radius.md)
          .layoutWeight(1)
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L698'; })
        .onBlur(() => { if (this.tvFocus === 'L698') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L698'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
        .onClick(() => {
          Haptics.tap();
          this.reset();
        })
      }
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('步数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.moves) + '/' + String(this.diffTotal))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('成对磁铁'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).textOverflow({ overflow: TextOverflow.Ellipsis }).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.goodDominoes()) + '/8')).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('已定格'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint).maxLines(1).minFontSize(8).maxFontSize(FontSize.xxs)
        Text((String(this.placed()) + '/' + String(CELLS))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
      }
      .width('100%')

      Column({ space: Space.xs }) {
        ForEach(this.rows, (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(this.rows, (c: number) => {
              Stack() {
              Text(this.marks[(r * N + c)] === PLUS ? '＋' : (this.marks[(r * N + c)] === MINUS ? '－' : ''))
              .fontSize(FontSize.xxl)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.marks[(r * N + c)] === PLUS ? Palette.rose : Palette.sky)
              }
              .width(MAG_CELL).height(MAG_CELL)
              .backgroundColor(this.marks[(r * N + c)] === PLUS ? '#33F43F5E' : (this.marks[(r * N + c)] === MINUS ? '#330EA5E9' : this.theme.surface))
              .borderRadius(Radius.sm)
              .border({ width: 1, color: this.theme.line })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              // ★ 2026-10-15 补动画：ForEach 重建的元素加 transition（否则是硬切）
              .transition(TransitionEffect.OPACITY.animation({ duration: Motion.fast, curve: Motion.snap() })
                .combine(TransitionEffect.scale({ x: 0.85, y: 0.85 })))
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L581'; })
              .onBlur(() => { if (this.tvFocus === 'L581') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L581', Radius.sm))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((r * N + c)); }); })
              .onClick(() => {
              Haptics.tick();
              this.tap((r * N + c));
              })
            }, (c: number) => 'mc' + r + '-' + c)
            Column({ space: 1 }) {
            Text(String(this.rowClue[(r)]) + '＋')
            .fontSize(FontSize.sm)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.plusInRow((r)) === this.rowClue[(r)] ? Palette.emerald : this.theme.inkSoft)
            Text(TG2('现 {0}', String(this.plusInRow((r)))))
            .fontSize(FontSize.xxs)
            .fontColor(this.theme.inkFaint)
            }
            .width(CLUE_W)
            .height(CLUE_W)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(this.theme.surface)
            .borderRadius(Radius.xs)
          }
          .width('100%')
        }, (r: number) => 'mr' + r)

        Row({ space: Space.xs }) {
          ForEach(this.rows, (c: number) => {
            Column({ space: 1 }) {
            Text(String(this.colClue[(c)]) + '＋')
            .fontSize(FontSize.sm)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.plusInCol((c)) === this.colClue[(c)] ? Palette.emerald : this.theme.inkSoft)
            Text(TG2('现 {0}', String(this.plusInCol((c)))))
            .fontSize(FontSize.xxs)
            .fontColor(this.theme.inkFaint)
            }
            .width(MAG_CELL)
            .height(CLUE_W)
            .justifyContent(FlexAlign.Center)
            .backgroundColor(this.theme.surface)
            .borderRadius(Radius.xs)
          }, (c: number) => 'mq' + c)
          Row().width(CLUE_W).height(CLUE_W)
        }
        // ★ 2026-11-14 23:5x 修回归：格子层不能加 maxWidth（会让 layoutWeight 失效、棋盘缩成左侧一块）；
        .width(4 * MAG_CELL + CLUE_W + 4 * Space.xs)
        // ★ 2026-11-15 dump：Row 宽对了（276vp）但**高度没设**⇒ 只拿到 154px（一个格子高），
        //   4 个格子竖向需 4×52=208vp ⇒ 纵向溢出。补上高度。
        // ★ 2026-11-15：每个 Column 除了 4 个格子，**上面还有两行线索文字**
        //   （`Text(colClue+'＋')` + `Text('现 N')`）⇒ 原来只算 4 格的高度少了这两行、内容在 Row 内部溢出。
        //   4×52+3+24 = 235vp < 可用 293vp ✅ ⇒ 格子还能用回作者原本的 52。
        //   ⚠️ 2026-11-23：原来这行高度写成 4*MAG_CELL+3=211vp ⇒ 列线索文字在 211 高的 Row 里
        //   垂直居中后落到屏幕外（dump 里整行节点都没有）。改成线索单元固定的 CLUE_W 高。
        .height(CLUE_W)
      }
      // ★ 2026-11-23（Windows 复测）：原来这里 width('100%') ⇒ 棋盘行各自铺满整宽、
      //   格子靠左排，右侧留一大片空；作者注释写着「水平居中」但从未生效。
      //   改成与棋盘同宽的固定宽，让父级 Column 的 alignItems(Center) 真正居中。
      .width(4 * MAG_CELL + CLUE_W + 4 * Space.xs)
      // ★ 2026-11-15：显式尺寸后棋盘只占左侧（宽 4×40+44+24=228vp / 可用 813vp）⇒ 水平居中。
      .alignItems(HorizontalAlign.Center)
      // ★ 2026-11-23：棋盘宽 276vp 已含内容宽，若再加左右各 10vp padding 会挤掉 20vp、
      //   第 5 列线索被压出右边界 ⇒ 只保留上下 padding。
      .padding({ top: Space.sm, bottom: Space.sm })
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.md)

      Text(this.tip)
        .fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Text(TG('每块磁铁（横向两格）必须一正一负；右侧/下方数字是该行该列 ＋ 的个数'))
        .fontSize(FontSize.xxs)
        .fontColor(this.theme.inkFaint)

    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Start)
  }








}
