/**
 * 旋转迷宫 🌀（id: rotating_maze）
 * 7×7 迷宫，每走 2 步整体顺时针转 90°；走到出口 🏁 ⇒ 通关，步数用尽 ⇒ 失败。
 * 进度：步数 / 转体次数 / 与出口的曼哈顿距离。
 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { Tv } from '../core/Tv';

const N: number = 7; const CELLS: number = N * N;
// ★★ 2026-10-13 修复尺寸越界（困难档 ×1.3 ⇒ 10×10 = 100 格，
//   而数组原来按 CELLS = 49 开 ⇒【困难档必越界】✗）
const MAX_N: number = 10;
const MAX_CELLS: number = MAX_N * MAX_N; const DMAX: number = 64; const TURN_EVERY: number = 2;
const DR: number[] = [-1, 0, 1, 0]; const DC: number[] = [0, 1, 0, -1];
const ROWS: number[] = [0, 1, 2, 3, 4, 5, 6];

/**
 * 顺时针 90°：格 (r,c) → (c, n-1-r)
 *
 * ★ 2026-10-23：加 n 参数。
 *   迷宫按 diffTotal 生成（5/7/9），但这里用模块常量 N=7 换算坐标
 *   ⇒ 5×5 与 9×9 时旋转会算到盘外或错位。
 */
function rotIdx(i: number, n: number): number {
  const r: number = Math.floor(i / n); const c: number = i % n;
  return c * n + (n - 1 - r);
}
/** 左上角能否走到右下角（旋转不改变连通性，判一次就够） */
function reachable(w: number[], n: number): boolean {
  const seen: boolean[] = new Array<boolean>(MAX_CELLS).fill(false); const q: number[] = [0];
  seen[0] = true; let head: number = 0;
  while (head < q.length) {
    const cur: number = q[head]; head++;
    if (cur === n * n - 1) { return true; }
    const r: number = Math.floor(cur / n); const c: number = cur % n;
    for (let d = 0; d < 4; d++) {
      const nr: number = r + DR[d]; const nc: number = c + DC[d];
      if (nr < 0 || nr >= n || nc < 0 || nc >= n) { continue; }
      const nb: number = nr * n + nc;
      if (w[nb] === 1 || seen[nb]) { continue; }
      seen[nb] = true; q.push(nb);
    }
  }
  return false;
}
// ★★ 2026-10-13 修复循环上界（困难档 ×1.3 ⇒ 棋盘更大）
function genWalls(n: number): number[] {
  for (let t = 0; t < 50; t++) {
    const w: number[] = [];
    for (let i = 0; i < n * n; i++) { w.push(Math.random() < 0.3 ? 1 : 0); }
    w[0] = 0; w[n * n - 1] = 0;
    if (reachable(w, n)) { return w; }
  }
  return new Array<number>(MAX_CELLS).fill(0);
}

@Component
export struct GRotatingMaze {
  /** ★★★ 2026-10-16 BUG #24：HUD 数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法：棋盘边长（原 N=7）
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
  @State private diffTotal: number = GameDiff.sizeNow(7);
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;

  /** 0..diffTotal-1（读 @State 建依赖） */
  private rowIdx(): number[] {
    const n2: number = this.diffTotal > 1 ? this.diffTotal : 2;
    const a2: number[] = [];
    for (let i2 = 0; i2 < n2; i2++) { a2.push(i2); }
    return a2;
  }
  onFinish: (r: GameResult) => void = () => {};
  @State walls: number[] = []; @State pos: number = 0; @State goal: number = 0;
  @State steps: number = 0; @State turns: number = 0; @State turnIn: number = TURN_EVERY;
  @State over: boolean = false; @State won: boolean = false; @State note: string = '';
  private startAt: number = 0; private done: boolean = false;

  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GRotatingMaze')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(7);
     this.reset(); }
  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // ═══════════ 演示动画（项目 C）═══════════
  // 沙盒规则：跑 Hint.DEMO_STEPS 步或一旦 over 就立刻停，然后 reset()
  //   ⇒ 演完就是干净开局，成绩/记录不可能被污染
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
    if (this.over) {
      return true;
    }
    this.aiGo(0);
    return !this.over;
  }

  /** 提示：下一步往哪走 */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    const d: number = this.aiDir();
    if (d < 0) { return Hint.none('none'); }
    const dir: string = d === 0 ? TG('上') : (d === 1 ? TG('右') : (d === 2 ? TG('下') : TG('左')));
    return Hint.make([], TG2('往「{0}」走一步（每 2 步整盘转 90°，这条线照样通）', dir),
      TG2('Step {0} (the board turns every 2 steps; the route stays valid)', dir), t0);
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
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
  }

  private reset(): void {
    this.walls = genWalls(this.diffTotal); this.pos = 0;
    this.goal = this.diffTotal * this.diffTotal - 1; this.steps = 0; this.turns = 0;
    this.turnIn = TURN_EVERY; this.over = false; this.won = false; this.done = false;
    this.note = TG('走到 🏁 出口；每走 2 步迷宫会转 90°'); this.startAt = Date.now();
  }
  /** 墙、人、出口一起顺时针转 90° */
  private spin(): void {
    const next: number[] = new Array<number>(MAX_CELLS).fill(0);
    for (let i = 0; i < this.diffTotal * this.diffTotal; i++) { next[rotIdx(i, this.diffTotal)] = this.walls[i]; }
    this.walls = next; this.pos = rotIdx(this.pos, this.diffTotal);
    this.goal = rotIdx(this.goal, this.diffTotal); this.turns++;
  }
  /** d: 0 上 1 右 2 下 3 左（屏幕方向） */
  private step(d: number): void {
    if (this.over) { return; }
    const nr: number = Math.floor(this.pos / this.diffTotal) + DR[d]; const nc: number = this.pos % this.diffTotal + DC[d];
    if (nr < 0 || nr >= this.diffTotal || nc < 0 || nc >= this.diffTotal) { this.note = TG('撞到外框，换个方向 🧱'); return; }
    const nb: number = nr * this.diffTotal + nc;
    if (this.walls[nb] === 1) { this.note = TG('前面是墙 🧱'); return; }
    this.pos = nb; this.steps++;
    if (this.pos === this.goal) { this.note = TG('摸到出口 🎉'); this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true); return; }
    this.turnIn = this.turnIn - 1;
    if (this.turnIn <= 0) {
      this.turnIn = TURN_EVERY; this.spin(); this.note = TG2("🌀 迷宫转了！已走 {0} 步",Digits(String(this.steps), this.langCode));
    } else { this.note = TG2('再走 {0} 步就要转',Digits(String(this.turnIn), this.langCode)); }
    if (this.steps >= DMAX) { this.note = TG('步数用尽，困在里面 😵'); this.finish(false); }
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true; this.over = true; this.won = solved;
    // ★★★ 2026-11-08（game-balancer）修「越难分越少 + 输比赢多」两个反直觉：
    //   ① 原式 `80 + (DMAX - steps) * 2` 拿**写死的 DMAX=64** 当分母，而棋盘随难度 5/7/9
    //      ⇒ 最短解是 8/12/16（4000 局 BFS 实测），同样"打得最漂亮"却是
    //        简单 192 / 普通 184 / 困难 **176** —— **越难分越少**（与"烧脑该多给"相反）。
    //   ② 原输局 `steps*2 + turns*3`：困难档走满 63 步 + 30 转 ≈ 216 > 赢局 176
    //      ⇒ **故意把步数走光，分数比通关还高**（最高分会记住这个数）。
    //   ⇒ 效率按「本档 par」归一（par = 2(n-1)，与随机迷宫实测最短解一致，且与棋盘无关地落在 0~1），
    //     再乘档位权重 `0.7 + 0.1n`（5→1.2 / 7→1.4 / 9→1.6）⇒ 难度越高分越高；
    //     输局封顶 40×权重，恒低于赢局下限 80×权重 ⇒ 再也不会「输 > 赢」。
    const par: number = Math.max(4, 2 * (this.diffTotal - 1));
    const span: number = DMAX - par > 4 ? DMAX - par : 4;
    let eff: number = (DMAX - this.steps) / span;
    if (eff < 0) { eff = 0; }
    if (eff > 1) { eff = 1; }
    const mul: number = 0.7 + 0.1 * this.diffTotal;
    let prog: number = this.steps / par;
    if (prog > 1) { prog = 1; }
    const raw: number = solved
      ? Math.round((80 + 80 * eff) * mul)
      : Math.round(40 * mul * prog);
    const res: GameResult = { gameId: 'rotating_maze', solved: solved, score: raw, durationMs: Date.now() - this.startAt, levelReached: this.turns };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(res);
  }
  private gap(): number {
    return Math.abs(Math.floor(this.goal / this.diffTotal) - Math.floor(this.pos / this.diffTotal)) + Math.abs(this.goal % this.diffTotal - this.pos % this.diffTotal);
  }

  /** AI 用：BFS 从脚下到出口，返回下一步方向（0 上 1 右 2 下 3 左；-1 = 无路） */
  private aiDir(): number {
    const n: number = this.diffTotal;
    const total: number = n * n;
    if (this.pos === this.goal) { return -1; }
    const prev: number[] = new Array<number>(total).fill(-2);
    const q: number[] = [this.pos];
    prev[this.pos] = -1;
    let head: number = 0;
    let found: boolean = false;
    while (head < q.length) {
      const cur: number = q[head];
      head = head + 1;
      if (cur === this.goal) { found = true; break; }
      const r: number = Math.floor(cur / n);
      const c: number = cur % n;
      for (let d = 0; d < 4; d++) {
        const nr: number = r + DR[d];
        const nc: number = c + DC[d];
        if (nr < 0 || nr >= n || nc < 0 || nc >= n) { continue; }
        const nb: number = nr * n + nc;
        if (this.walls[nb] === 1 || prev[nb] !== -2) { continue; }
        prev[nb] = cur;
        q.push(nb);
      }
    }
    if (!found) { return -1; }
    let c2: number = this.goal;
    while (prev[c2] >= 0 && prev[c2] !== this.pos) { c2 = prev[c2]; }
    if (prev[c2] !== this.pos) { return -1; }
    const r0: number = Math.floor(this.pos / n);
    const k0: number = this.pos % n;
    const r1: number = Math.floor(c2 / n);
    const k1: number = c2 % n;
    for (let d = 0; d < 4; d++) {
      if (r0 + DR[d] === r1 && k0 + DC[d] === k1) { return d; }
    }
    return -1;
  }

  /** AI 用：朝出口走一步（整盘旋转是刚体变换，路线一直有效） */
  private aiGo(_d: number): void {
    const d: number = this.aiDir();
    if (d >= 0) { this.step(d); }
  }

  build() {
    Column({ space: Space.sm }) {
      // ★ 演示条（共用组件；未演示时高度为 0，不占位）
      DemoBar({ on: this.demoId >= 0, msg: this.demoMsg })
      HintBar({
        showHint: true,
        onHintTap: () => { this.askHint(); },
        onAutoTap: () => { this.askAuto(); },
        demoOn: false,
        disabled: this.demoId >= 0,
        autoOn: this.autoId >= 0
      })
      Row({ space: Space.sm }) {
        Column({ space: 2 }) {
        Text((TG('步数'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((this.steps + '/' + DMAX)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('转体'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text(Digits(String(this.turns), this.langCode)).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
        Column({ space: 2 }) {
        Text((TG('距离'))).fontSize(FontSize.xxs).fontColor(this.theme.inkFaint)
        Text((String(this.gap()))).fontSize(FontSize.md).fontWeight(FontWeight.Bold).fontColor(this.theme.ink)
        }.layoutWeight(1).padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      }.width('100%')
      Row({ space: Space.xs }) {
        Text('🌀').accessibilityLevel('no').fontSize(FontSize.lg).width(24).height(24).textAlign(TextAlign.Center).rotate({ angle: this.turns * 90 })
          .animation({ duration: Motion.base, curve: Motion.snap() })
        Text(this.note).fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() }).fontColor(this.theme.inkSoft).layoutWeight(1)
      }.width('100%')
      Column({ space: 2 }) {
        ForEach(this.rowIdx(), (r: number) => {
          Row({ space: 2 }) {
            ForEach(this.rowIdx(), (c: number) => { Stack() {
            Text(this.pos === (r * this.diffTotal + c) ? '🙂' : (this.goal === (r * this.diffTotal + c) ? '🏁' : '')).fontSize(FontSize.md)
            }.layoutWeight(1).aspectRatio(1).borderRadius(Radius.xs)
            .backgroundColor(this.walls[(r * this.diffTotal + c)] === 1 ? (this.theme.isDark ? '#2A2A2A' : '#B9C2D0') : this.theme.surfaceAlt)
            .animation({ duration: Motion.fast, curve: Motion.snap() }) }, (c: number) => 'c' + c)
          }.width(Math.min(Bp.width - 2 * Space.lg, Math.max(140, Bp.height - (Bp.isShort() ? 360 : 440))))
        }, (r: number) => 'r' + r)
      }.width('100%').padding(Space.xs).backgroundColor(this.theme.surface).borderRadius(Radius.md).shadow(Shadow.card)
      Row({ space: Space.xs }) {
        Button(('←'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).layoutWeight(1).height(Cell.of(42)).fontSize(FontSize.lg).fontColor(this.theme.ink)
        .backgroundColor(this.theme.surface).borderRadius(Radius.sm).onClick(() => { Haptics.tap(); this.step((3)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L379'; })
        .onBlur(() => { if (this.tvFocus === 'L379') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L379', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.step((3)); }); })
        Button(('↑'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).layoutWeight(1).height(Cell.of(42)).fontSize(FontSize.lg).fontColor(this.theme.ink)
        .backgroundColor(this.theme.surface).borderRadius(Radius.sm).onClick(() => { Haptics.tap(); this.step((0)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L385'; })
        .onBlur(() => { if (this.tvFocus === 'L385') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L385', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.step((0)); }); })
        Button(('↓'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).layoutWeight(1).height(Cell.of(42)).fontSize(FontSize.lg).fontColor(this.theme.ink)
        .backgroundColor(this.theme.surface).borderRadius(Radius.sm).onClick(() => { Haptics.tap(); this.step((2)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L391'; })
        .onBlur(() => { if (this.tvFocus === 'L391') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L391', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.step((2)); }); })
        Button(('→'))
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).layoutWeight(1).height(Cell.of(42)).fontSize(FontSize.lg).fontColor(this.theme.ink)
        .backgroundColor(this.theme.surface).borderRadius(Radius.sm).onClick(() => { Haptics.tap(); this.step((1)); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L397'; })
        .onBlur(() => { if (this.tvFocus === 'L397') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L397', Radius.sm))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.step((1)); }); })
      }.width('100%')
      Button(this.over ? (this.won ? TG('再来一局 🎉') : TG('再试一次')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } })
        .fontSize(FontSize.md).fontColor(Accent.inkOn(this.won ? Palette.emerald : Palette.primary)).backgroundColor(this.won ? Palette.emerald : Palette.primary)
        .borderRadius(Radius.md).width('100%').height(Cell.of(46)).onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L405'; })
        .onBlur(() => { if (this.tvFocus === 'L405') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L405'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    }).width('100%').height('100%').justifyContent(FlexAlign.Start)
  }




}
