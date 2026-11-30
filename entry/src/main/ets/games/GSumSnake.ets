/**
 * 数蛇 sum_snake（4×4）—— 从蛇头出发沿相邻格延伸，路径上数字之和正好等于目标
 *
 * 契约：@Prop theme ／ @Prop @Watch('onRestart') restartToken ／ onFinish
 * 胜负：和 = 目标 ⇒ 通关；和 > 目标 ⇒ 撑爆失败（数字全为正，只能回退）
 * 进度：当前和 ／ 目标 ／ 步数
 */

import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { DemoBar } from '../components/DemoBar';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
// ★ 2026-10-23 第二期：通用提示层
import { Hint, HintResult } from '../ai/Hint';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const N: number = 4;
const CELLS: number = N * N;

function tint(hex: string, isDark: boolean): string {
  return (isDark ? '#3A' : '#33') + hex.substring(1);
}

@Component
export struct GSumSnake {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 N=4；简单 ×0.7 / 普通 ×1 / 困难 ×1.3）
  //   ⚠️ 光改常量没用 —— 渲染原本用的是写死的 [0, 1, 2, 3]，上面已一并改成按尺寸生成
  @State private diffTotal: number = GameDiff.sizeNow(4);

  /** 0..diffTotal-1（读 @State 建依赖，ArkUI 才追踪得到） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};

  @State nums: number[] = [];
  @State path: number[] = [];
  @State target: number = 0;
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
  @State steps: number = 0;
  @State over: boolean = false;
  @State won: boolean = false;
  @State score: number = 0;

  private startAt: number = 0;

  aboutToAppear(): void {
    LanRace.noteStart();  // ★ 竞速模式：本局开始计时
    this.startAt = Date.now();
    this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GSumSnake')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }

  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(4);
    this.reset();
  }

  private nbrs(i: number): number[] {
    const out: number[] = [];
    const r: number = Math.floor(i / this.diffTotal);
    const c: number = i % this.diffTotal;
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

  private adjacent(a: number, b: number): boolean {
    return this.nbrs(a).indexOf(b) >= 0;
  }

  private sumOf(p: number[]): number {
    let s: number = 0;
    for (let i = 0; i < p.length; i++) {
      s += this.nums[p[i]];
    }
    return s;
  }

  private reset(): void {
    const nums: number[] = [];
    for (let i = 0; i < this.diffTotal * this.diffTotal; i++) {
      nums.push(1 + Math.floor(Math.random() * 9));
    }
    // 随机自避路径：它的和就是目标 ⇒ 保证有解
    // ★ 2026-11-28（第五批）：简单档 3×3=9 格，蛇头却从固定 16 格里取 ⇒ NaN 目标。
    const head: number = Math.floor(Math.random() * (this.diffTotal * this.diffTotal));
    const p: number[] = [head];
    const want: number = 4 + Math.floor(Math.random() * 4);
    let guard: number = 0;
    while (p.length < want && guard < 200) {
      guard++;
      const cur: number = p[p.length - 1];
      const free: number[] = this.nbrs(cur).filter((k: number) => p.indexOf(k) < 0);
      if (free.length === 0) {
        break;
      }
      p.push(free[Math.floor(Math.random() * free.length)]);
    }
    let sum: number = 0;
    for (let i = 0; i < p.length; i++) {
      sum += nums[p[i]];
    }
    this.nums = nums;
    this.path = [head];
    this.target = sum;
    this.steps = 0;
    this.over = false;
    this.won = false;
    this.score = 0;
    this.startAt = Date.now();
  }

  /**
   * ★ 2026-10-23 第二期：数蛇提示（真求解器）
   *
   * 规则：从蛇头出发沿相邻格延伸，路径上数字之和**正好等于**目标才赢；
   *       超过目标立刻输。
   *
   * ⇒ DFS：从当前路径尾出发，只走没走过的相邻格，和超过目标就剪枝，
   *        和正好等于目标就成功。
   * ⇒ 提示**只报下一步走哪一格**。
   */
  private dfsSnake(cur: number, sum: number, used: boolean[], out: number): boolean {
    if (sum === this.target) {
      return true;
    }
    if (sum > this.target) {
      return false;
    }
    const ns: number[] = this.nbrs(cur);
    for (let t = 0; t < ns.length; t++) {
      const nx: number = ns[t];
      if (used[nx]) {
        continue;
      }
      used[nx] = true;
      if (this.dfsSnake(nx, sum + this.nums[nx], used, out)) {
        used[nx] = false;
        return true;
      }
      used[nx] = false;
    }
    return false;
  }

  private findNextSnake(): number {
    const cur: number = this.path[this.path.length - 1];
    let sum: number = this.sumOf(this.path);
    if (sum === this.target) {
      return -1;
    }
    const used: boolean[] = new Array<boolean>(CELLS).fill(false);
    for (let i = 0; i < this.path.length; i++) {
      used[this.path[i]] = true;
    }
    const ns: number[] = this.nbrs(cur);
    for (let t = 0; t < ns.length; t++) {
      const nx: number = ns[t];
      if (used[nx]) {
        continue;
      }
      const nsum: number = sum + this.nums[nx];
      if (nsum > this.target) {
        continue;
      }
      const u2: boolean[] = used.slice();
      u2[nx] = true;
      if (this.dfsSnake(nx, nsum, u2, -1)) {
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
    const nx: number = this.findNextSnake();
    if (nx < 0) {
      return Hint.none('none');
    }
    const r: number = Math.floor(nx / this.diffTotal) + 1;
    const c: number = (nx % this.diffTotal) + 1;
    const add: number = this.nums[nx];
    const sum: number = this.sumOf(this.path) + add;
    return Hint.make([nx],
      TG4('接第 {0} 行第 {1} 列（+{2}，累计 {3}）', String(r), String(c), String(add), String(sum)),
      TG4('Extend to row {0}, column {1} (+{2}, total {3})', String(r), String(c), String(add), String(sum)), t0);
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
    Hint.toastResult(r, TG('这一步算不出来'));
  }

  /**
   * ★★ 2026-10-24 第二期：AI 代打（一次接一格）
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
    const nx: number = this.findNextSnake();
    if (nx < 0) {
      return false;
    }
    this.tap(nx);
    return !this.over;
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

  private tap(i: number): void {
    if (this.over) {
      return;
    }
    const p: number[] = this.path.slice();
    if (p.length > 1 && p[p.length - 1] === i) {
      p.pop();                       // 点蛇尾 = 回退一格
      this.path = p;
      return;
    }
    if (p.indexOf(i) >= 0) {
      return;
    }
    const last: number = p[p.length - 1];
    if (!this.adjacent(last, i)) {
      return;
    }
    p.push(i);
    this.path = p;
    this.steps++;
    const s: number = this.sumOf(p);
    if (s === this.target) {
      this.over = true;
      this.won = true;
      const sec: number = Math.floor((Date.now() - this.startAt) / 1000);
      const extra: number = p.length > 3 ? p.length - 3 : 0;
      this.score = Math.max(60, 320 - sec * 2 - extra * 15);
      this.finish(true);
      return;
    }
    if (s > this.target) {
      this.over = true;
      this.won = false;
      this.score = 0;
      this.finish(false);
    }
  }

  private finish(solved: boolean): void {
    const r: GameResult = {
      gameId: 'sum_snake',
      solved: solved,
      score: this.score,
      durationMs: Date.now() - this.startAt,
      levelReached: this.path.length
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }

  private tip(): string {
    if (this.over) {
      return this.won ? TG2("正好等于目标 🎉 得分 {0}",Digits(String(this.score), this.langCode)) : TG('超过目标，蛇撑爆了');
    }
    return TG('点相邻格延伸；点蛇尾回退一格');
  }

  private cellBg(i: number): string {
    if (this.path.indexOf(i) >= 0) {
      return tint(Palette.cyan, this.theme.isDark);
    }
    return this.theme.surface;
  }

  private cellLine(i: number): string {
    const idx: number = this.path.indexOf(i);
    if (idx === 0) {
      return Palette.cyan;
    }
    const last: number = this.path[this.path.length - 1];
    if (i === last && this.path.length > 1) {
      return Palette.berry;
    }
    return this.theme.line;
  }

  private cellLineW(i: number): number {
    const idx: number = this.path.indexOf(i);
    if (idx === 0) {
      return 2;
    }
    const last: number = this.path[this.path.length - 1];
    return (i === last && this.path.length > 1) ? 2 : 1;
  }

  build() {
    Column({ space: Bp.isShort() ? Space.sm : Space.md }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('当前和'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.sumOf(this.path))))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.sm)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('目标'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.target), this.langCode))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.sm)
        .shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('步数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.steps), this.langCode))
        .fontSize(FontSize.lg)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.theme.ink)
        }
        .layoutWeight(1)
        .padding(Space.xs)
        .backgroundColor(this.theme.surface)
        .borderRadius(Radius.sm)
        .shadow(Shadow.card)
      }
      .width('100%')

      Column({ space: Space.xs }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(this.rowIdx(), (c: number) => {
              Stack() {
              Text(String(this.nums[(r * this.diffTotal + c)]))
              .fontSize(FontSize.md)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.path.indexOf((r * this.diffTotal + c)) >= 0 ? Palette.primaryDeep : this.theme.inkSoft)
              }
              .layoutWeight(1)
              .aspectRatio(1)
              .backgroundColor(this.cellBg((r * this.diffTotal + c)))
              .borderRadius(Radius.xs)
              .border({ width: this.cellLineW((r * this.diffTotal + c)), color: this.cellLine((r * this.diffTotal + c)) })
              .animation({ duration: Motion.fast, curve: Motion.snap() })
              // ★ 2026-10-15 补动画：ForEach 重建的元素加 transition（否则是硬切）
              .transition(TransitionEffect.OPACITY.animation({ duration: Motion.fast, curve: Motion.snap() })
                .combine(TransitionEffect.scale({ x: 0.85, y: 0.85 })))
              .onClick(() => {
              Haptics.tick();
              this.tap((r * this.diffTotal + c));
              })
              .focusable(Tv.on())
              .onFocus(() => { this.tvFocus = 'L505'; })
              .onBlur(() => { if (this.tvFocus === 'L505') { this.tvFocus = ''; } })
              .outline(Tv.focusOutline(this.tvFocus === 'L505', Radius.xs))
              .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap((r * this.diffTotal + c)); }); })
            }, (c: number) => 'c' + c)
          }
          .width('100%')
        }, (r: number) => 'r' + r)
      }
      .width('100%')
      .aspectRatio(1)
      // ★ 2026-10-30 平板横屏：正方形场地被宽度锁死（1280vp 宽 ⇒ 1280vp 高），
      //   超出 533vp 的屏高 ⇒ 场地被裁。限高让 aspectRatio 反推能装下的最大正方形。
      .constraintSize({ maxHeight: Math.max(140, Bp.height - 360) })
      .padding(Space.sm)
      .backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.lg)

      Row({ space: Space.md }) {
        Text(this.tip())
          .fontSize(FontSize.sm)
          .fontColor(this.over
            ? (this.won ? Palette.emerald : Palette.rose)
            : this.theme.inkSoft)
          .layoutWeight(1).maxLines(2).textOverflow({ overflow: TextOverflow.Ellipsis })
        Button(TG('提示'))
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(Accent.inkOn(Palette.cyan))
          .backgroundColor(Palette.cyan)
          .borderRadius(Radius.md)
          .width(96)
          .height(Cell.tap(44))
          .onClick(() => {
            this.askHint();
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L540'; })
          .onBlur(() => { if (this.tvFocus === 'L540') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L540'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askHint(); }); })
        Button(LanRace.isRacing() ? TG('联机禁用')
          : (this.demoId >= 0 ? TG('演示中…') : (this.autoId >= 0 ? TG('停代打') : TG('AI 代打'))))
          .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(Accent.inkOn(Palette.violet !== undefined ? Palette.violet : Palette.cyan))
          .backgroundColor(Palette.violet !== undefined ? Palette.violet : Palette.cyan)
          .borderRadius(Radius.md)
          .width(96)
          .height(Cell.tap(44))
          .onClick(() => {
            this.askAuto();
          })
                    // ★★★ 2026-11-01 奥森硬约束：**AI 代打在联机对战中不能启用**
          //   这 16 款是自绘按钮行，HintBar 那套保护没走到它们身上
          .enabled(!LanRace.isRacing())
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L558'; })
          .onBlur(() => { if (this.tvFocus === 'L558') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L558'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { this.askAuto(); }); })
        Button(TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
          .fontSize(FontSize.md)
          .fontColor(Accent.inkOn(Palette.cyan))
          .backgroundColor(Palette.cyan)
          .borderRadius(Radius.md)
          .width(96)
          .height(Cell.tap(44))
          .onClick(() => {
            Haptics.tap();
            this.reset();
          })
          .focusable(Tv.on())
          .onFocus(() => { this.tvFocus = 'L573'; })
          .onBlur(() => { if (this.tvFocus === 'L573') { this.tvFocus = ''; } })
          .outline(Tv.focusOutline(this.tvFocus === 'L573'))
          .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
      }
      .width('100%')

      Text(TG('🐍 蛇头在外框高亮；紫色外框是蛇尾（点它回退）'))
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
