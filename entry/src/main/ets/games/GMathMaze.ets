/**
 * 数学迷宫（Math Maze）—— 5×5 🌀
 *
 * 规则：从左上角出发走到右下角 🏁，只能上下左右走、且不能走回头路；
 *       走过的格子的数字全部累加，**总路径和必须恰好等于目标数**。
 * 胜负：到达终点时和正好等于目标 ⇒ 通关；中途超出目标 / 步数用尽 / 到达终点时不等 ⇒ 失败。
 * 出题：先随机开一条通路，把通路上的数字之和当目标 ⇒ 保证一定有解。
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
// ★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const N: number = 5;
const CELLS: number = N * N;
// ★★ 2026-10-13 修复尺寸越界（困难档 ×1.3 ⇒ 7×7 = 49 格，
//   而数组原来按 CELLS = 25 开 ⇒【困难档必越界】✗）
const MAX_N: number = 7;
const MAX_CELLS: number = MAX_N * MAX_N;
// ★★★ 2026-11-08 **简单档 100% 赢不了**（game-balancer）：
//   `GOAL = CELLS - 1 = 24` 写死，而棋盘按难度放大（`sizeNow(5)` = 4/5/7）
//   ⇒ 简单档 4×4 只有 **16 格**，24 越界 ⇒ **永远不会触发胜利**。
//   ⇒ 删掉常量，改成按当前棋盘算 `this.diffTotal * this.diffTotal - 1`（`GPathFinder` 已有正确范式）。
const MAX_PATH: number = 13;
const MAX_STEPS: number = 20;
const NODE_CAP: number = 20000;

function range(n: number): number[] {
  const a: number[] = [];
  for (let i = 0; i < n; i++) {
    a.push(i);
  }
  return a;
}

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

@Component
export struct GMathMaze {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 N=5）
  //   ⚠️ 渲染原本用 ForEach(this.rows)，已改成 ForEach(this.rowIdx())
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
  @State private diffTotal: number = GameDiff.sizeNow(5);

  /** 终点格号（按当前棋盘算 —— 简单 4×4=15 / 普通 5×5=24 / 困难 7×7=48） */
  private goal(): number {
    const n: number = this.diffTotal > 1 ? this.diffTotal : 2;
    return n * n - 1;
  }

  /** 0..diffTotal-1（读 @State 建依赖） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};

  @State private vals: number[] = new Array<number>(MAX_CELLS).fill(0);
  @State private target: number = 0;
  @State private trail: number[] = [0];
  @State private over: boolean = false;
  @State private won: boolean = false;
  @State private tip: string = TG(TG(TG('点相邻格子往前走，和要刚好等于目标')));

  private startAt: number = 0;
  private finished: boolean = false;
  private nodes: number = 0;
  private rows: number[] = range(this.diffTotal);

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GMathMaze')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(5);
    this.reset();
  }

  private rowOf(i: number): number {
    return Math.floor(i / this.diffTotal);
  }

  private colOf(i: number): number {
    return i % this.diffTotal;
  }

  private nbrs(i: number): number[] {
    const out: number[] = [];
    const r: number = this.rowOf(i);
    const c: number = this.colOf(i);
    if (r > 0) {
      out.push(i - this.diffTotal);
    }
    if (r < this.diffTotal - 1) {
      out.push(i + this.diffTotal);
    }
    if (c > 0) {
      out.push(i - 1);
    }
    if (c < this.diffTotal - 1) {
      out.push(i + 1);
    }
    return out;
  }

  // ── 出题：随机自避通路 (0,0) → (4,4) ──

  private walk(path: number[], used: boolean[]): boolean {
    this.nodes++;
    if (this.nodes > NODE_CAP) {
      return false;
    }
    const cur: number = path[path.length - 1];
    if (cur === this.goal()) {
      return true;
    }
    if (path.length >= MAX_PATH) {
      return false;
    }
    const ns: number[] = this.nbrs(cur);
    const perm: number[] = shuffled(ns.length);
    for (let t = 0; t < perm.length; t++) {
      const nx: number = ns[perm[t]];
      if (used[nx]) {
        continue;
      }
      used[nx] = true;
      path.push(nx);
      if (this.walk(path, used)) {
        return true;
      }
      path.pop();
      used[nx] = false;
    }
    return false;
  }

  /** 兜底：4 个「右」+ 4 个「下」随机排列 ⇒ 单调阶梯路，必然合法 */
  private staircase(): number[] {
    const moves: number[] = [];
    for (let i = 0; i < this.diffTotal - 1; i++) {
      moves.push(1);   // 右
      moves.push(2);   // 下
    }
    for (let i = moves.length - 1; i > 0; i--) {
      const j: number = Math.floor(Math.random() * (i + 1));
      const t: number = moves[i];
      moves[i] = moves[j];
      moves[j] = t;
    }
    const path: number[] = [0];
    let r: number = 0;
    let c: number = 0;
    for (let i = 0; i < moves.length; i++) {
      if (moves[i] === 1) {
        c++;
      } else {
        r++;
      }
      path.push(r * this.diffTotal + c);
    }
    return path;
  }

  private genPath(): number[] {
    for (let attempt = 0; attempt < 200; attempt++) {
      const path: number[] = [0];
      const used: boolean[] = new Array<boolean>(MAX_CELLS).fill(false);
      used[0] = true;
      this.nodes = 0;
      if (this.walk(path, used)) {
        return path;
      }
    }
    return this.staircase();
  }

  private reset(): void {
    const path: number[] = this.genPath();
    const vals: number[] = new Array<number>(MAX_CELLS).fill(0);
    let sum: number = 0;
    for (let i = 0; i < path.length; i++) {
      vals[path[i]] = 1 + Math.floor(Math.random() * 9);
      sum += vals[path[i]];
    }
    for (let i = 0; i < this.diffTotal * this.diffTotal; i++) {
      if (vals[i] === 0) {
        vals[i] = 1 + Math.floor(Math.random() * 9);
      }
    }
    this.vals = vals;
    this.target = sum;
    this.trail = [0];
    this.over = false;
    this.won = false;
    this.finished = false;
    this.tip = TG(TG(TG('点相邻格子往前走，和要刚好等于目标')));
    this.startAt = Date.now();
  }

  // ── 状态 ──

  private sumNow(): number {
    let s: number = 0;
    for (let i = 0; i < this.trail.length; i++) {
      s += this.vals[this.trail[i]];
    }
    return s;
  }

  /**
   * ★ 2026-10-23 第二期：数学迷宫提示（真求解器）
   *
   * 规则：从左上走到右下，不能回头；路径上的数字之和必须等于目标。
   * ⇒ DFS：从当前格出发，维护"已访问 + 当前和"，超过目标就剪枝，
   *        走到右下且和相等就成功。
   * ⇒ 提示**只报下一步走哪一格**（报整条路径玩家也用不上，因为格子会变）。
   */
  private dfsSum(cur: number, sum: number, visited: boolean[], out: number): boolean {
    if (cur === this.goal()) {
      return sum === this.target;
    }
    const ns: number[] = this.nbrs(cur);
    for (let t = 0; t < ns.length; t++) {
      const nx: number = ns[t];
      if (visited[nx]) {
        continue;
      }
      const nsum: number = sum + this.vals[nx];
      if (nsum > this.target) {
        continue;                      // 剪枝：和只会越来越大（值都 ≥1）
      }
      visited[nx] = true;
      if (this.dfsSum(nx, nsum, visited, out)) {
        if (out < 0) {
          // 记下"第一步"：回溯到最外层时才知道，所以用返回值链传递
        }
        visited[nx] = false;
        return true;
      }
      visited[nx] = false;
    }
    return false;
  }

  private findNext(): number {
    const start: number = this.trail[this.trail.length - 1];
    if (start === this.goal()) {
      return -1;
    }
    const visited: boolean[] = new Array<boolean>(MAX_CELLS).fill(false);
    for (let i = 0; i < this.trail.length; i++) {
      visited[this.trail[i]] = true;
    }
    let sum: number = this.sumNow();
    const ns: number[] = this.nbrs(start);
    for (let t = 0; t < ns.length; t++) {
      const nx: number = ns[t];
      if (visited[nx]) {
        continue;
      }
      const nsum: number = sum + this.vals[nx];
      if (nsum > this.target) {
        continue;
      }
      const v2: boolean[] = visited.slice();
      v2[nx] = true;
      if (this.dfsSum(nx, nsum, v2, -1)) {
        return nx;
      }
    }
    return -1;
  }

  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const nx: number = this.findNext();
    if (nx < 0) {
      return Hint.none('none');
    }
    const r: number = Math.floor(nx / this.diffTotal) + 1;
    const c: number = (nx % this.diffTotal) + 1;
    const add: number = this.vals[nx];
    const sum: number = this.sumNow() + add;
    return Hint.make([nx],
      TG4('走第 {0} 行第 {1} 列（+{2}，累计 {3}）', String(r), String(c), String(add), String(sum)),
      TG4('Step to row {0}, column {1} (+{2}, total {3})', String(r), String(c), String(add), String(sum)), t0);
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // computeHint 返回"下一步走哪格"（findNext 是 DFS 找的一条完整路）
  // ⇒ 代打就按它一格一格走。
  // ═══════════ 演示动画（项目 C）═══════════
  // ★ 两条退出路径：
  //   ① 演完 6 步（demoFinish）⇒ **必须 reset()**：成绩/记录回到干净开局
  //   ② 玩家碰了（demoStop）  ⇒ **不 reset**：他们那一下就是要开始玩
  // ═══════════ 演示动画 · 三拍（2026-11-01 批量铺）
  // ★ 为什么改：旧版是 `demoStep()` 里一个 tick 直接 `autoStep()`，
  //   匀速连发 ⇒ 玩家看到的是"格子自己在变"，不知道在演什么。
  //   新版分三拍：引导(720ms) → 执行(280ms) → 结果(1150ms)，3 轮 ≈ 6.5 秒。
  // ★ 不计分：演示前快照，结束或一碰屏幕时原样恢复。
  private demoBeat(): number {
    if (this.demoId < 0) { return -1; }

    if (this.demoPhase === 0) {
      if (this.demoRound >= 3) { this.demoFinish(); return -1; }
      // ★★ 2026-11-01：演示文案改用**游戏自己算出来的提示**（computeHint 的 zh）。
      //   原来这里写的是通用的「看清楚：这是第 N 步」，等于什么都没说；
      //   而每款游戏本来就知道"这一步该指哪里"，它的 zh 就是最好的演示文案。
      //   算不出来（预算超时/无解）时才退回通用文案。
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
    // ★★ 2026-11-01 修回归：演示**自然结束**时也必须 reset。
    //   否则棋盘停在"演示玩过的状态"、分数是演示加的分 —— 玩家一进来就是残局。
    //   （第一版模板漏了这一句，333 款全部中招；真机"步数 1/25"就是它。）
    this.reset();
  }

  private demoStop(): void {
    if (this.demoId >= 0) {
      Demo.stop(this.demoId);
      this.demoId = -1;
    }
    this.demoFinish();   // 里面已 reset，不再重复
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
    const r: HintResult = this.computeHint();
    if (!r.ok || r.cells.length === 0) {
      return false;
    }
    this.step(r.cells[0]);
    return !this.over;
  }

  private askAuto(): void {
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
    Haptics.tap();
    const r: HintResult = Hint.run(() => this.computeHint());
    Hint.toastResult(r, TG('这一步算不出来'));
  }

  private steps(): number {
    return this.trail.length - 1;
  }

  private stuck(): boolean {
    const cur: number = this.trail[this.trail.length - 1];
    const ns: number[] = this.nbrs(cur);
    for (let k = 0; k < ns.length; k++) {
      if (this.trail.indexOf(ns[k]) < 0) {
        return false;
      }
    }
    return true;
  }

  private finish(solved: boolean): void {
    if (this.finished) {
      return;
    }
    this.finished = true;
    const diff: number = Math.abs(this.target - this.sumNow());
    const r: GameResult = {
      gameId: 'math_maze',
      solved: solved,
      score: solved ? Math.max(150, 1200 - this.steps() * 40) : Math.max(0, 300 - diff * 10),
      durationMs: Date.now() - this.startAt,
      levelReached: this.steps()
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private lose(why: string): void {
    if (this.finished) {
      return;
    }
    this.over = true; this.won = false;
    this.tip = why;
    this.finish(false);
  }

  private step(to: number): void {
    if (this.over) {
      return;
    }
    const cur: number = this.trail[this.trail.length - 1];
    if (this.trail.indexOf(to) >= 0 || this.nbrs(cur).indexOf(to) < 0) {
      this.tip = TG(TG(TG('只能走到相邻的、没走过的格子')));
      return;
    }
    const nt: number[] = this.trail.slice();
    nt.push(to);
    this.trail = nt;
    const s: number = this.sumNow();
    if (to === this.goal()) {
      if (s === this.target) {
        this.over = true;
        this.won = true;
        this.tip = TG2('🎉 刚好 {0}，通关！', String(this.target));
        this.finish(true);
      } else {
        this.lose(TG2('到达终点时是 {0}，不等于目标 {1}', String(s), String(this.target)));
      }
      return;
    }
    if (s > this.target) {
      this.lose(TG2('和已到 {0}，超出目标 {1}', String(s), String(this.target)));
      return;
    }
    if (this.steps() >= MAX_STEPS) {
      this.lose(TG('步数用尽，重开一题吧'));
      return;
    }
    if (this.stuck()) {
      this.lose(TG(TG('走进死胡同，没有能走的格子了')));
      return;
    }
    this.tip = TG2('当前和 {0} · 还差 {1}', String(s), String(this.target - s));
  }

  private undo(): void {
    if (this.over || this.trail.length <= 1) {
      return;
    }
    const nt: number[] = this.trail.slice();
    nt.pop();
    this.trail = nt;
    this.tip = TG2('退回一格，当前和 {0}', String(this.sumNow()));
  }

  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
        showHint: false,
        onAutoTap: () => { this.askAuto(); },
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('目标'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.target), this.langCode)).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG(TG('当前和')))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.sumNow()))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG(TG('还差')))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.target - this.sumNow()))).fontSize(FontSize.lg).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.sm)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.md)
        .shadow(Shadow.card)
      }
      .width('100%')

      Column({ space: Space.xs }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(this.rowIdx(), (c: number) => {
              Stack() {
              Column({ space: 1 }) {
              Text(String(this.vals[(r * this.diffTotal + c)]))
              .fontSize(FontSize.xl)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.theme.ink)
              Text((r * this.diffTotal + c) === this.goal() ? '🏁' : (this.trail.length > 0 && (r * this.diffTotal + c) === this.trail[0] ? TG('起') : ''))
              .fontSize(FontSize.xxs)
              .fontColor(this.theme.inkFaint)
              }
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.trail.length > 0 && (r * this.diffTotal + c) === this.trail[this.trail.length - 1]
              ? Palette.tint('33')
              : (this.trail.indexOf((r * this.diffTotal + c)) >= 0 ? '#2210B981' : this.theme.surface))
              .borderRadius(Radius.sm)
              .border({ width: 1, color: this.theme.line })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L602'; })
              .onBlur(() => { if (this.tvFocus === 'L602') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L602', Radius.sm))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.step((r * this.diffTotal + c)); }); })
              .onClick(() => {
              Haptics.tick();
              this.step((r * this.diffTotal + c));
              })
            }, (c: number) => 'xc' + r + '-' + c)
          }
          .width('100%')
        }, (r: number) => 'xr' + r)
      }
      // ★ 2026-11-12（判据 1928/1939）：棋盘 `width('100%')` + 格子 `aspectRatio(1)` ⇒ 按宽度撑到 790px，
      //   越界 84px。按「限宽即限高」封顶：4×4 格 + 说明行 + 按钮行 ⇒ `Bp.height - 330`。
      .width(Math.min(Bp.width - 2 * Space.lg, Math.max(140, Bp.height - 420)))
      .padding(Space.sm)
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.md)

      Text(this.tip)
        .fontSize(FontSize.sm)
        .fontColor(this.over ? (this.won ? Palette.emerald : Palette.rose) : this.theme.inkSoft).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })

      Row({ space: Space.md }) {
        Button(TG('提示'))
          .fontSize(FontSize.sm)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(44)
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L631'; })
          .onBlur(() => { if (this.tvFocus === 'L631') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L631'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
          .onClick(() => {
            this.askHint();
          })
        Button(TG('退一步'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(this.theme.ink)
          .backgroundColor(this.theme.surfaceAlt)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.tap(44))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L645'; })
          .onBlur(() => { if (this.tvFocus === 'L645') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L645'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.undo(); }); })
          .onClick(() => {
            Haptics.tap();
            this.undo();
          })
        Button(this.over ? (this.won ? TG('已通关 🎉') : TG('已结束')) : TG('重开一题'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(Accent.inkOn(Palette.orange))
          .backgroundColor(Palette.orange)
          .borderRadius(Radius.md)
          .layoutWeight(1)
          .height(Cell.tap(44))
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L660'; })
          .onBlur(() => { if (this.tvFocus === 'L660') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L660'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
          .onClick(() => {
            Haptics.tap();
            this.reset();
          })
      }
      .width('100%')

      Text(TG2("步数 {0}/{1} · 从左上角走到右下角 🏁，和要刚好等于目标", String(this.steps()),Digits(String(MAX_STEPS), this.langCode)))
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
