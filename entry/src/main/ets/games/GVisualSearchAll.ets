/** 视觉搜索进阶 📐（id: visual_search_all）
 * 把满屏相似水果里的每一个 🍎 都点掉，点错扣 2 秒；每过一轮目标更多、时间重置；
 * 3 轮全找完 ⇒ 通关，任一环节超时 ⇒ 失败。 */
import { FontSize, Space, Radius, Palette, Motion, Theme, Shadow, Cell, Accent } from '../core/Design';
import { Demo } from '../core/Demo';
import { Bp } from '../core/Bp';
import { Haptics } from '../core/Haptics';
import { GameDiff } from '../core/GameDiff';
import { TG, TG2, TG4 } from '../core/GameI18n';
import { Hint, HintResult } from '../ai/Hint';
import { HintBar } from '../components/HintBar';
import { DemoBar } from '../components/DemoBar';
import { GameResult } from '../core/GameRegistry';
import { LanRace } from '../core/LanRace';
import { Digits } from '../core/I18n';
import { AppClock } from '../core/AppClock';
import { Tv } from '../core/Tv';
const N: number = 6;
const TOTAL: number = N * N;
const ROWS: number[] = [0, 1, 2, 3, 4, 5];
const ROUNDS: number = 3;
const SECS: number = 22;
const TARGET: string = '🍎';
const DECOY: string[] = ['🍒', '🍅'];
@Component
export struct GVisualSearchAll {
  /** ★★★ 2026-10-16 BUG #24：数字要走 Digits ⇒ 必须自己观察 lang（ArkUI 只认 @State/@Prop/@StorageProp 的读取） */
  @StorageProp('lang') langCode: string = 'zh';
  @Prop theme: Theme = Theme.light();
  @Prop @Watch('onRestart') restartToken: number = 0;

  // ★ 难度作用到玩法（size）：ROUNDS 按难度换算（简单/普通/困难）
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
  @State private diffTotal: number = GameDiff.sizeNow(ROUNDS);
  /** ★ 2026-10-16 通关庆祝 */
  @State private winK: number = 1;
  onFinish: (r: GameResult) => void = () => {};
  @State cells: string[] = [];
  @State isTarget: boolean[] = [];
  @State found: boolean[] = [];
  @State round: number = 0;
  @State left: number = SECS;
  @State score: number = 0;
  @State over: boolean = false;
  @State won: boolean = false;
  @State note: string = '';
  private startAt: number = 0;
  private done: boolean = false;
  private timer: number = -1;
  aboutToAppear(): void {
    LanRace.noteStart(); this.reset();
    // ★ 演示：进来 3 秒内没人动就开始演（一碰就停，见根容器 .onTouch）
    if (Hint.demoOnce('GVisualSearchAll')) {
      setTimeout(() => { this.demoStart(); }, 3000);
    }
  }
  onRestart(): void {
    this.diffTotal = GameDiff.sizeNow(ROUNDS);
     this.reset(); }
  aboutToDisappear(): void { this.clearTimer(); }
  private clearTimer(): void {
    if (this.timer >= 0) { clearInterval(this.timer); this.timer = -1; }
  }
  private reset(): void {
    this.clearTimer();
    this.round = 0; this.score = 0; this.over = false; this.won = false; this.done = false;
    this.startAt = Date.now();
    this.setup();
  }
  private need(): number { return 3 + this.round; }
  private setup(): void {
    const at: number[] = [];
    const n: number = this.need();
    while (at.length < n) {
      const i: number = Math.floor(Math.random() * TOTAL);
      if (at.indexOf(i) < 0) { at.push(i); }
    }
    const cs: string[] = [];
    const tg: boolean[] = [];
    const fd: boolean[] = [];
    for (let i = 0; i < TOTAL; i++) {
      const hit: boolean = at.indexOf(i) >= 0;
      tg.push(hit); fd.push(false);
      cs.push(hit ? TARGET : DECOY[Math.floor(Math.random() * DECOY.length)]);
    }
    this.cells = cs; this.isTarget = tg; this.found = fd; this.left = SECS;
    this.note = TG2('把 {0} 全点掉 · 点错扣 2 秒', TARGET);
    this.clearTimer();
    this.timer = setInterval(() => {
      if (AppClock.isPaused()) { return; }
      if (this.over) { return; }
      this.left = this.left - 1;
      if (this.left <= 0) { this.note = TG('时间到'); this.finish(false); }
    }, 1000);
  }
  private foundCount(): number {
    let n: number = 0;
    for (let i = 0; i < this.found.length; i++) { if (this.found[i]) { n++; } }
    return n;
  }
  /** 提示：和代打同一个循环，只把"点"换成"说" */
  private computeHint(): HintResult {
    const t0: number = Date.now();
    if (this.over) {
      return Hint.none('none');
    }
    for (let i = 0; i < this.isTarget.length; i++) {
      if (this.isTarget[i] && !this.found[i]) {
        return Hint.make([i],
          TG2('点第 {0} 个', String(i + 1)),
          TG2('Tap number {0}', String(i + 1)), t0);
      }
    }
    return Hint.none('none');
  }

  // ═══════════ AI 代打（2026-10-24 第三期）═══════════
  // ★ 变体⑦：这款存着真值数组 isTarget / found
  //   ⇒ 不问提示，直接点"是目标且还没找到"的那一格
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
    for (let i = 0; i < this.isTarget.length; i++) {
      if (this.isTarget[i] && !this.found[i]) {
        this.tap(i);
        return !this.over;
      }
    }
    return false;
  }

  private askHint(): void {
    Haptics.tap();
    const r: HintResult = this.computeHint();
    Hint.toastResult(r, TG('这一步看不出答案'));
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

  private tap(i: number): void {
    if (this.over || this.found[i]) { return; }
    if (!this.isTarget[i]) {
      this.left = Math.max(1, this.left - 2);
      this.note = TG('❌ 点错了，扣 2 秒');
      return;
    }
    const fd: boolean[] = this.found.slice();
    fd[i] = true;
    this.found = fd;
    const got: number = this.foundCount();
    if (got < this.need()) { this.note = '✅ ' + String(got) + '/' + String(this.need()); return; }
    this.score += 60 + this.left * 3;
    if (this.round + 1 >= this.diffTotal) { this.winK = 1.18; setTimeout(() => { this.winK = 1; }, 320); this.finish(true); return; }
    this.round++;
    this.setup();
  }
  private finish(solved: boolean): void {
    if (this.done) { return; }
    this.done = true; this.over = true; this.won = solved;
    this.clearTimer();
    if (solved) { this.score += this.left * 2; }
    const r: GameResult = {
      gameId: 'visual_search_all', solved: solved, score: this.score,
      durationMs: Date.now() - this.startAt, levelReached: this.round + 1
    };
    LanRace.noteDone();  // ★ 竞速模式：上报用时（没在竞速时是空操作）
    this.onFinish(r);
  }
  build() {
    Column({ space: Space.xxs }) {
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
      Text(TG4('第 {0}/{1} 轮 · 找到 {2}/{3}', Math.min(this.round + 1, this.diffTotal), this.diffTotal, this.foundCount(), this.need())

        + TG2(' · 剩余 {0}s · 得分 {1}', Math.max(this.left, 0), this.score))
        .fontSize(FontSize.sm).fontColor(this.theme.inkSoft).width('100%')
        .padding(Space.sm).backgroundColor(this.theme.surface).borderRadius(Radius.md)
      Column({ space: Space.xs }) {
        ForEach(ROWS, (r: number) => {
          Row({ space: Space.xs }) {
            ForEach(ROWS, (c: number) => {
              this.cell(r * N + c)
            }, (c: number) => 'vc' + c)
          }
          .width('100%')
        }, (r: number) => 'vr' + r)
      }
      // 2026-11-13 真机截图：**第三行格子整行被切**（只露上沿）+ 底部提示行完全不见
      //   ⇒ 盘面是方形格 `aspectRatio` ⇒ **限宽即限高**（判据 1966）
      .width(Math.min(Bp.width - 2 * Space.lg, // ★ 2026-11-15（判据 2734）：底部提示只剩 32px。
      //   盘面是 aspectRatio(1) 的方形格 ⇒ 限宽即限高，放开 -220→-240 就能让出 ~20vp=60px。
      // ★ 2026-11-22（判据 3119）：竖屏「重开」被切掉大半（blkh=40px 而完整应 137px ⇒ 缺 97px ≈ 31vp）
      //   缺 31 + 留 10 ⇒ 竖屏 reserve 240 → 281；横屏（isShort）保持 240 逐字不变。
      Bp.isShort() ? Math.max(200, Bp.height - 240) : Math.max(200, Bp.height - 301)))
      .padding(Space.sm).backgroundColor(this.theme.surfaceAlt)
      .borderRadius(Radius.lg).shadow(Shadow.card)
      Text(this.note).fontSize(FontSize.sm)
        // ★ 通关庆祝
        .scale({ x: this.winK, y: this.winK })
        .animation({ duration: Motion.slow, curve: Motion.spring() }).fontColor(this.theme.inkSoft)
        .textAlign(TextAlign.Center).width('100%')
      Button(this.over ? (this.won ? TG('再来一局 🎉') : TG('再试一次')) : TG('重开'))
      // ★（1880 补漏）矮屏不渲染「重开」（页头 ↻ 同动作，判据 1859/1867）
      .visibility(Bp.isShort() ? Visibility.None : Visibility.Visible)
      .stateStyles({ pressed: { .scale({ x: 0.96, y: 0.96 }) }, normal: { .scale({ x: 1, y: 1 }) } }).fontSize(FontSize.md)
        .fontColor(Accent.inkOn(this.won ? Palette.emerald : Palette.primary)).borderRadius(Radius.md).width('100%').height(Cell.of(46))
        .backgroundColor(this.won ? Palette.emerald : Palette.primary)
        .onClick(() => { Haptics.tap(); this.reset(); })
        .focusable(Tv.on())
        .onFocus(() => { this.tvFocus = 'L317'; })
        .onBlur(() => { if (this.tvFocus === 'L317') { this.tvFocus = ''; } })
        .outline(Tv.focusOutline(this.tvFocus === 'L317'))
        .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tap(); this.reset(); }); })
    }
    .onTouch((e: TouchEvent) => {
      // ★ 演示：玩家一碰就停（不吞掉这次点击，事件照常往下传）
      if (this.demoId >= 0 && e.type === TouchType.Down) { this.demoStop(); }
    })
    .width('100%').height('100%').justifyContent(FlexAlign.Start)
  }
  @Builder
  cell(i: number) {
    Stack() {
      Text(this.cells.length > i ? this.cells[i] : '').fontSize(FontSize.lg)
        .opacity(this.found.length > i && this.found[i] ? 0.35 : 1)
    }
    .layoutWeight(1).aspectRatio(1).borderRadius(Radius.sm)
    .backgroundColor(this.found.length > i && this.found[i] ? Palette.emerald : this.theme.surface)
    .animation({ duration: Motion.fast, curve: Motion.snap() })
    .onClick(() => { Haptics.tick(); this.tap(i); })
    .focusable(Tv.on())
    .onFocus(() => { this.tvFocus = 'L337'; })
    .onBlur(() => { if (this.tvFocus === 'L337') { this.tvFocus = ''; } })
    .outline(Tv.focusOutline(this.tvFocus === 'L337', Radius.sm))
    .onKeyEvent((e: KeyEvent) => { Tv.handleKey(e, () => { Haptics.tick(); this.tap(i); }); })
  }
}
